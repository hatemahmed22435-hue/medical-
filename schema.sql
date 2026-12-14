-- ============================================================
-- Medical Clinic Management Database
-- Reconstructed DDL from the current Supabase public schema
-- Project: urjfzhwoaqmzvmaaeiif
--
-- IMPORTANT:
-- 1) This is a schema reconstruction, not the original migration history.
-- 2) It creates tables, constraints, indexes implied by UNIQUE/PK,
--    enables RLS, and recreates the public view.
-- 3) RLS policies and private helper functions are intentionally
--    not recreated here; they must be exported separately and reviewed.
-- 4) auth.users is managed by Supabase Auth and is NOT created here.
-- ============================================================

create extension if not exists vector;

create schema if not exists public;

-- -------------------------
-- Lookup / identity tables
-- -------------------------

create table public.roles (
    role_id smallint generated always as identity primary key,
    role_name varchar(30) not null unique
);

create table public.specialties (
    specialty_id smallint generated always as identity primary key,
    name varchar(100) not null unique
);

create table public.users (
    user_id integer generated always as identity primary key,
    role_id smallint not null references public.roles(role_id),
    full_name varchar(120) not null,
    email varchar(255) not null unique,
    password_hash varchar(255) not null,
    is_active boolean not null default true,
    created_at timestamptz not null default now(),
    auth_user_id uuid unique
        references auth.users(id) on delete cascade
);

comment on column public.users.password_hash is
'Legacy compatibility field only. Authentication passwords are managed exclusively by Supabase Auth; never store or read passwords here.';

create table public.doctors (
    doctor_id integer generated always as identity primary key,
    user_id integer not null unique
        references public.users(user_id) on delete cascade,
    specialty_id smallint not null
        references public.specialties(specialty_id),
    license_no varchar(50) not null unique
);

create table public.patients (
    patient_id integer generated always as identity primary key,
    user_id integer not null unique
        references public.users(user_id) on delete cascade,
    birth_date date not null check (birth_date <= current_date),
    gender char(1) not null check (gender in ('F', 'M')),
    phone varchar(20),
    blood_type varchar(3)
        check (blood_type in ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'))
);

-- -------------------------
-- Appointments and visits
-- -------------------------

create table public.appointments (
    appointment_id integer generated always as identity primary key,
    patient_id integer not null references public.patients(patient_id),
    doctor_id integer not null references public.doctors(doctor_id),
    scheduled_at timestamptz not null,
    status varchar(15) not null default 'scheduled'
        check (status in ('scheduled', 'completed', 'cancelled', 'no_show')),
    unique (doctor_id, scheduled_at)
);

create table public.visits (
    visit_id integer generated always as identity primary key,
    appointment_id integer not null unique
        references public.appointments(appointment_id),
    notes text,
    weight_kg numeric(5,2) check (weight_kg > 0),
    height_cm numeric(5,2) check (height_cm > 0)
);

-- -------------------------
-- Diagnoses
-- -------------------------

create table public.diagnoses (
    diagnosis_id integer generated always as identity primary key,
    icd_code varchar(10) not null unique,
    name varchar(200) not null
);

create table public.patient_diagnoses (
    id integer generated always as identity primary key,
    patient_id integer not null references public.patients(patient_id),
    diagnosis_id integer not null references public.diagnoses(diagnosis_id),
    stage varchar(10),
    diagnosed_on date not null,
    unique (patient_id, diagnosis_id, diagnosed_on)
);

-- -------------------------
-- Drugs and treatment protocols
-- -------------------------

create table public.drugs (
    drug_id integer generated always as identity primary key,
    name varchar(150) not null unique,
    drug_type varchar(20) not null
        check (drug_type in ('chemo', 'hormonal', 'targeted', 'immuno', 'supportive')),
    unit varchar(10) not null default 'mg'
);

create table public.protocols (
    protocol_id integer generated always as identity primary key,
    name varchar(150) not null unique,
    therapy_type varchar(15) not null
        check (therapy_type in ('chemo', 'radiation', 'hormonal', 'combined')),
    cycle_days smallint not null check (cycle_days > 0),
    total_cycles smallint not null check (total_cycles > 0)
);

create table public.protocol_drugs (
    protocol_id integer not null
        references public.protocols(protocol_id) on delete cascade,
    drug_id integer not null references public.drugs(drug_id),
    day_in_cycle smallint not null check (day_in_cycle > 0),
    dose_per_m2 numeric(8,2) not null check (dose_per_m2 > 0),
    primary key (protocol_id, drug_id, day_in_cycle)
);

create table public.treatment_plans (
    plan_id integer generated always as identity primary key,
    patient_id integer not null references public.patients(patient_id),
    protocol_id integer not null references public.protocols(protocol_id),
    doctor_id integer not null references public.doctors(doctor_id),
    start_date date not null,
    status varchar(15) not null default 'active'
        check (status in ('active', 'completed', 'stopped'))
);

create table public.treatment_sessions (
    session_id integer generated always as identity primary key,
    plan_id integer not null
        references public.treatment_plans(plan_id) on delete cascade,
    cycle_no smallint not null check (cycle_no > 0),
    scheduled_date date not null,
    status varchar(15) not null default 'scheduled'
        check (status in ('scheduled', 'done', 'postponed', 'cancelled')),
    unique (plan_id, cycle_no)
);

create table public.session_drugs (
    session_id integer not null
        references public.treatment_sessions(session_id) on delete cascade,
    drug_id integer not null references public.drugs(drug_id),
    given_dose numeric(8,2) not null check (given_dose >= 0),
    primary key (session_id, drug_id)
);

-- -------------------------
-- Laboratory tests/results
-- -------------------------

create table public.lab_test_types (
    test_type_id integer generated always as identity primary key,
    name varchar(100) not null unique,
    unit varchar(20) not null,
    normal_min numeric(10,3),
    normal_max numeric(10,3),
    critical_low numeric(10,3),
    critical_high numeric(10,3),
    check (normal_min is null or normal_max is null or normal_min <= normal_max),
    check (critical_low is null or normal_min is null or critical_low <= normal_min),
    check (critical_high is null or normal_max is null or critical_high >= normal_max)
);

create table public.lab_results (
    result_id integer generated always as identity primary key,
    patient_id integer not null references public.patients(patient_id),
    test_type_id integer not null references public.lab_test_types(test_type_id),
    value numeric(10,3) not null,
    taken_at timestamptz not null default now()
);

create table public.alerts (
    alert_id integer generated always as identity primary key,
    result_id integer not null
        references public.lab_results(result_id) on delete cascade,
    doctor_id integer not null references public.doctors(doctor_id),
    severity varchar(10) not null default 'critical'
        check (severity in ('warning', 'critical')),
    status varchar(15) not null default 'new'
        check (status in ('new', 'acknowledged', 'resolved')),
    created_at timestamptz not null default now(),
    unique (result_id, doctor_id)
);

-- -------------------------
-- Chat
-- -------------------------

create table public.chat_sessions (
    chat_id integer generated always as identity primary key,
    patient_id integer not null references public.patients(patient_id),
    started_at timestamptz not null default now()
);

create table public.chat_messages (
    message_id bigint generated always as identity primary key,
    chat_id integer not null
        references public.chat_sessions(chat_id) on delete cascade,
    sender varchar(10) not null check (sender in ('patient', 'bot')),
    content text not null,
    sent_at timestamptz not null default now()
);

-- -------------------------
-- Knowledge base / embeddings
-- -------------------------

create table public.kb_documents (
    doc_id integer generated always as identity primary key,
    title varchar(255) not null,
    source_type varchar(30) not null
        check (source_type in ('protocol', 'guideline', 'patient_education', 'other'))
);

create table public.kb_chunks (
    chunk_id bigint generated always as identity primary key,
    doc_id integer not null
        references public.kb_documents(doc_id) on delete cascade,
    content text not null,
    embedding vector
);

-- -------------------------
-- View: open alerts
-- -------------------------

create or replace view public.v_open_alerts
with (security_invoker = true) as
select
    a.alert_id,
    a.severity,
    a.status,
    a.created_at,
    du.full_name as doctor_name,
    pu.full_name as patient_name,
    t.name as test_name,
    r.value,
    t.unit,
    t.normal_min,
    t.normal_max
from public.alerts a
join public.lab_results r on r.result_id = a.result_id
join public.lab_test_types t on t.test_type_id = r.test_type_id
join public.patients p on p.patient_id = r.patient_id
join public.users pu on pu.user_id = p.user_id
join public.doctors d on d.doctor_id = a.doctor_id
join public.users du on du.user_id = d.user_id
where a.status::text <> 'resolved'::text;

-- -------------------------
-- Enable Row Level Security
-- Policies are not included in this reconstruction.
-- -------------------------

alter table public.roles enable row level security;
alter table public.users enable row level security;
alter table public.specialties enable row level security;
alter table public.doctors enable row level security;
alter table public.patients enable row level security;
alter table public.appointments enable row level security;
alter table public.visits enable row level security;
alter table public.diagnoses enable row level security;
alter table public.patient_diagnoses enable row level security;
alter table public.drugs enable row level security;
alter table public.protocols enable row level security;
alter table public.protocol_drugs enable row level security;
alter table public.treatment_plans enable row level security;
alter table public.treatment_sessions enable row level security;
alter table public.session_drugs enable row level security;
alter table public.lab_test_types enable row level security;
alter table public.lab_results enable row level security;
alter table public.alerts enable row level security;
alter table public.chat_sessions enable row level security;
alter table public.chat_messages enable row level security;
alter table public.kb_documents enable row level security;
alter table public.kb_chunks enable row level security;

-- End of reconstructed schema.
