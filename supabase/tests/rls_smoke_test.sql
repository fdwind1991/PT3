-- Optional manual RLS smoke checks for a linked/local Supabase project.
-- Do not run with a service-role key. Run through authenticated client sessions
-- or adapt these checks inside the Swift opt-in live smoke tests.

-- Expected policy shape:
-- - unauthenticated insert into user tables fails
-- - authenticated users can select/insert/update rows where auth.uid() owns the row
-- - authenticated users cannot select/insert/update rows owned by another user

select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
  and tablename in (
    'profiles',
    'workout_sessions',
    'workout_exercises',
    'workout_sets',
    'recovery_metrics',
    'personalization_model_states',
    'sync_mutation_receipts'
  );

select policyname, tablename, qual, with_check
from pg_policies
where schemaname = 'public'
order by tablename, policyname;
