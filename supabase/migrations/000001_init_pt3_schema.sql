create extension if not exists pgcrypto;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  preferred_name text,
  gender_identity text,
  biological_sex_for_training text,
  training_norm_sex text,
  birth_year int,
  height_cm numeric,
  current_body_mass_kg numeric,
  preferred_units text,
  training_experience text,
  primary_goal text,
  natural_bodybuilding_assumption boolean default true,
  profile_completeness_score numeric,
  healthkit_profile_sync_enabled boolean default false,
  body_mass_auto_sync_enabled boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null
);

create table if not exists public.body_metric_snapshots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  measured_at timestamptz not null,
  body_mass_kg numeric,
  height_cm numeric,
  body_fat_percentage numeric,
  lean_body_mass_kg numeric,
  source text,
  confidence numeric,
  user_confirmed boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.workout_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  plan_id uuid null,
  day_type text,
  training_type text,
  started_at timestamptz not null,
  ended_at timestamptz null,
  readiness_score numeric,
  recovery_score numeric,
  neuromuscular_fatigue_score numeric,
  source text,
  session_rpe numeric,
  notes text,
  sync_status text,
  device_id text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.workout_exercises (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  session_client_id uuid not null,
  workout_session_id uuid references public.workout_sessions(id) on delete cascade,
  exercise_id text not null,
  exercise_name text,
  exercise_order int not null,
  target_sets int,
  target_rep_min int,
  target_rep_max int,
  target_rir numeric,
  notes text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.workout_sets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  workout_exercise_client_id uuid not null,
  workout_exercise_id uuid references public.workout_exercises(id) on delete cascade,
  set_number int not null,
  set_type text,
  load_kg numeric,
  reps int,
  target_reps int,
  rir numeric,
  rpe numeric,
  tempo_eccentric numeric,
  tempo_pause_lengthened numeric,
  tempo_concentric numeric,
  tempo_pause_shortened numeric,
  rest_seconds int,
  completed_at timestamptz,
  is_pr boolean default false,
  estimated_one_rep_max numeric,
  volume_load numeric,
  effective_reps_estimate numeric,
  pain_score numeric,
  technique_score numeric,
  rom_quality_score numeric,
  perceived_joint_stress numeric,
  form_breakdown boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.recovery_metrics (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  metric_date date not null,
  hrv_sdnn numeric,
  resting_heart_rate numeric,
  sleep_duration_minutes int,
  sleep_quality numeric,
  soreness_score numeric,
  stress_score numeric,
  subjective_readiness numeric,
  calculated_readiness numeric,
  source text,
  healthkit_derived boolean default false,
  cloud_sync_allowed boolean default false,
  notes text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id),
  constraint recovery_healthkit_cloud_consent check (healthkit_derived = false or cloud_sync_allowed = true)
);

create table if not exists public.muscle_analytics_snapshots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  date_range_start date not null,
  date_range_end date not null,
  muscle_id text not null,
  direct_sets numeric,
  indirect_sets numeric,
  effective_sets numeric,
  lengthened_sets numeric,
  shortened_sets numeric,
  volume_load numeric,
  average_rir numeric,
  fatigue_score numeric,
  recovery_debt numeric,
  status text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.coach_recommendations (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  recommendation_type text,
  priority text,
  title text,
  explanation text,
  action text,
  confidence numeric,
  evidence_grade text,
  accepted boolean default false,
  dismissed boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.daily_training_decisions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  decision_date date not null,
  selected_training_type text,
  priority text,
  confidence numeric,
  readiness_classification text,
  expected_stimulus numeric,
  expected_fatigue_cost numeric,
  interference_risk numeric,
  explanation text,
  accepted_by_user boolean,
  completed boolean,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.cardio_prescriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid not null,
  prescription_date date,
  cardio_type text,
  goal text,
  duration_minutes int,
  target_heart_rate_min int,
  target_heart_rate_max int,
  target_zone int,
  target_rpe numeric,
  preferred_timing text,
  interference_risk numeric,
  lower_body_fatigue_risk numeric,
  explanation text,
  completed boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, client_generated_id)
);

create table if not exists public.personalization_model_states (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  model_type text not null,
  model_version text not null,
  state_json jsonb not null,
  feature_schema_version text,
  science_rule_version text,
  guardrail_version text,
  cloud_sync_allowed boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, model_type),
  constraint personalization_cloud_consent check (cloud_sync_allowed = true)
);

create table if not exists public.sync_mutation_receipts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_mutation_id uuid not null,
  idempotency_key text not null,
  entity_type text not null,
  entity_client_id uuid not null,
  operation text not null,
  received_at timestamptz default now(),
  applied_at timestamptz,
  result_status text,
  result_hash text,
  unique(user_id, idempotency_key)
);

create trigger set_profiles_updated_at before update on public.profiles for each row execute function public.set_updated_at();
create trigger set_body_metric_snapshots_updated_at before update on public.body_metric_snapshots for each row execute function public.set_updated_at();
create trigger set_workout_sessions_updated_at before update on public.workout_sessions for each row execute function public.set_updated_at();
create trigger set_workout_exercises_updated_at before update on public.workout_exercises for each row execute function public.set_updated_at();
create trigger set_workout_sets_updated_at before update on public.workout_sets for each row execute function public.set_updated_at();
create trigger set_recovery_metrics_updated_at before update on public.recovery_metrics for each row execute function public.set_updated_at();
create trigger set_muscle_analytics_snapshots_updated_at before update on public.muscle_analytics_snapshots for each row execute function public.set_updated_at();
create trigger set_coach_recommendations_updated_at before update on public.coach_recommendations for each row execute function public.set_updated_at();
create trigger set_daily_training_decisions_updated_at before update on public.daily_training_decisions for each row execute function public.set_updated_at();
create trigger set_cardio_prescriptions_updated_at before update on public.cardio_prescriptions for each row execute function public.set_updated_at();
create trigger set_personalization_model_states_updated_at before update on public.personalization_model_states for each row execute function public.set_updated_at();
