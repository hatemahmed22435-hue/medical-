# NABD Medical Center — Database Schema

PostgreSQL database schema for the NABD Medical Center oncology clinic management project, hosted on Supabase.

## Repository contents

- `schema.sql` — reconstructed DDL for the 22 tables in the `public` schema, the `v_open_alerts` view, and Row Level Security (RLS) enablement statements.
- `README.md` — project/database documentation and restoration notes.

## Database overview

The public schema contains these 22 tables:

1. `roles`
2. `specialties`
3. `users`
4. `doctors`
5. `patients`
6. `appointments`
7. `visits`
8. `diagnoses`
9. `patient_diagnoses`
10. `drugs`
11. `protocols`
12. `protocol_drugs`
13. `treatment_plans`
14. `treatment_sessions`
15. `session_drugs`
16. `lab_test_types`
17. `lab_results`
18. `alerts`
19. `chat_sessions`
20. `chat_messages`
21. `kb_documents`
22. `kb_chunks`

The schema supports user roles, doctor and patient profiles, appointments and visits, diagnoses, oncology drugs and treatment protocols, treatment plans and sessions, laboratory results and alerts, patient chat, and a knowledge base with vector embeddings.

It also defines the view `public.v_open_alerts`, which presents unresolved alerts with related patient, doctor, and laboratory information.

## Important scope and restoration notes

**`schema.sql` is a reconstructed public-schema DDL snapshot, not the original Supabase migration history or a guaranteed complete backup of the live project.** It defines the 22 public tables, their documented columns and constraints, the `v_open_alerts` view, and RLS enablement.

The following are not recreated by this file and must be exported separately from the source Supabase project if a complete environment backup is required:

- RLS policies (the tables are set to enable RLS, but policies are not included here).
- Private-schema objects, including helper functions and private indexes.
- Grants and all object-level privileges.
- Triggers, functions, and any indexes not represented by table primary-key/unique constraints.
- Supabase Auth users and project-level configuration.
- Table data, Storage objects, Edge Functions, secrets, and frontend code.

The `users.auth_user_id` column references `auth.users(id)`. The `auth` schema is managed by Supabase Auth; this script does not create it or create Auth accounts. Apply this script only in a Supabase/PostgreSQL environment where the required Supabase Auth schema and the `vector` extension are available.

The `users.password_hash` column is retained for legacy schema compatibility. Authentication passwords should be managed by Supabase Auth; do not store plaintext passwords in this column.

## Applying the schema

1. Create or select the intended Supabase project.
2. Review `schema.sql` before execution. It contains `CREATE TABLE` statements and should not be run blindly against a database that already contains these objects.
3. Ensure the `vector` extension is available and that Supabase Auth has created the `auth.users` relation.
4. Run the script in the Supabase SQL Editor or with a PostgreSQL client connected to the intended database.
5. Export and apply the matching RLS policies, grants, triggers, functions, and additional indexes separately.
6. Verify table definitions, foreign keys, RLS policies, and application access after restoration.

## Security

- Keep this repository **Private** unless the schema has been reviewed and approved for public release.
- Never commit database passwords, Supabase service-role keys, API keys, access tokens, `.env` files, or patient-identifiable data.
- Do not include real patient records or medical documents in this repository.
- Treat schema metadata as project-sensitive information even when it contains no patient rows.

## Project metadata

- Platform: Supabase
- Database: PostgreSQL
- Schema covered: `public`
- Public tables documented: 22
- Main view: `public.v_open_alerts`
