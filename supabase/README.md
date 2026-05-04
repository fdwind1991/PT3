# PT 3.0 Supabase Backend

This directory contains the backend schema, RLS policies, indexes and Edge Function scaffolds for PT 3.0.

The MVP sync path is client-authenticated upsert through Supabase Auth and RLS. Workout logging remains local-first; Supabase sync is asynchronous.

## Local Setup

1. Install Supabase CLI.
2. Copy `supabase/.env.example` to `supabase/.env.local`.
3. Set local values outside Git.
4. Apply migrations in a local or hosted Supabase project.

Example:

```sh
supabase secrets set --env-file supabase/.env.local
```

Do not commit local env files or secret keys.

## Security

- All user tables have RLS enabled.
- User rows are scoped by `auth.uid()`.
- `profiles.id` must equal `auth.uid()`.
- Client apps use only URL plus publishable/anon key.
- HealthKit-derived data and personalization state require explicit consent flags before cloud sync.
