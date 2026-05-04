create table if not exists public.analysis_engine_versions (
  id uuid primary key default gen_random_uuid(),
  engine_name text not null,
  engine_version text not null,
  science_rule_version text not null,
  exercise_seed_version text,
  personalization_model_version text,
  description text,
  active boolean default false,
  created_at timestamptz default now(),
  unique(engine_name, engine_version)
);

create table if not exists public.analysis_runs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_generated_id uuid,
  run_type text not null,
  status text not null,
  triggered_by text not null,
  date_range_start date,
  date_range_end date,
  engine_version text,
  science_rule_version text,
  exercise_seed_version text,
  input_data_hash text,
  output_hash text,
  confidence numeric,
  error_code text,
  error_message text,
  started_at timestamptz,
  finished_at timestamptz,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  constraint analysis_runs_type_check check (run_type in (
    'muscle_analytics',
    'data_quality',
    'recommendation_audit',
    'outcome_labeling',
    'feature_extraction',
    'full_user_recompute'
  )),
  constraint analysis_runs_status_check check (status in (
    'queued',
    'running',
    'succeeded',
    'failed',
    'cancelled'
  )),
  constraint analysis_runs_trigger_check check (triggered_by in (
    'user_action',
    'workout_sync',
    'scheduled_job',
    'manual_admin',
    'migration',
    'test'
  )),
  constraint analysis_runs_confidence_check check (confidence is null or (confidence >= 0 and confidence <= 1))
);

create table if not exists public.analysis_run_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  analysis_run_id uuid references public.analysis_runs(id) on delete cascade,
  entity_type text not null,
  entity_id uuid,
  entity_client_id uuid,
  status text not null,
  input_hash text,
  output_hash text,
  issue_count int default 0,
  notes text,
  created_at timestamptz default now(),
  constraint analysis_run_items_issue_count_check check (issue_count >= 0)
);

create table if not exists public.server_muscle_analytics_snapshots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  analysis_run_id uuid references public.analysis_runs(id),
  date_range_start date not null,
  date_range_end date not null,
  muscle_id text not null,
  direct_sets numeric,
  indirect_sets numeric,
  fractional_sets numeric,
  effective_sets numeric,
  lengthened_effective_sets numeric,
  shortened_effective_sets numeric,
  volume_load numeric,
  average_rir numeric,
  failure_exposure numeric,
  local_fatigue_score numeric,
  systemic_fatigue_score numeric,
  recovery_debt numeric,
  joint_stress_score numeric,
  status text,
  confidence numeric,
  engine_version text,
  science_rule_version text,
  input_data_hash text,
  output_hash text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  deleted_at timestamptz null,
  unique(user_id, date_range_start, date_range_end, muscle_id, engine_version),
  constraint server_muscle_analytics_status_check check (status is null or status in (
    'underdosed',
    'productive',
    'high',
    'excessive',
    'recovery_limited',
    'unknown'
  )),
  constraint server_muscle_analytics_confidence_check check (confidence is null or (confidence >= 0 and confidence <= 1))
);

create table if not exists public.analysis_job_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  analysis_run_id uuid references public.analysis_runs(id),
  job_name text not null,
  job_type text not null,
  status text not null,
  rows_processed int default 0,
  duration_ms int,
  error_code text,
  error_message text,
  metadata_json jsonb,
  created_at timestamptz default now(),
  constraint analysis_job_logs_rows_processed_check check (rows_processed >= 0),
  constraint analysis_job_logs_duration_check check (duration_ms is null or duration_ms >= 0)
);

alter table public.analysis_engine_versions enable row level security;
alter table public.analysis_runs enable row level security;
alter table public.analysis_run_items enable row level security;
alter table public.server_muscle_analytics_snapshots enable row level security;
alter table public.analysis_job_logs enable row level security;

create policy analysis_engine_versions_select_authenticated
on public.analysis_engine_versions
for select
to authenticated
using (true);

create policy analysis_runs_select_own on public.analysis_runs for select using (auth.uid() = user_id);
create policy analysis_runs_insert_own on public.analysis_runs for insert with check (auth.uid() = user_id);
create policy analysis_runs_update_own on public.analysis_runs for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy analysis_run_items_select_own on public.analysis_run_items for select using (auth.uid() = user_id);
create policy analysis_run_items_insert_own on public.analysis_run_items for insert with check (auth.uid() = user_id);
create policy analysis_run_items_update_own on public.analysis_run_items for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy server_muscle_analytics_snapshots_select_own on public.server_muscle_analytics_snapshots for select using (auth.uid() = user_id);
create policy server_muscle_analytics_snapshots_insert_own on public.server_muscle_analytics_snapshots for insert with check (auth.uid() = user_id);
create policy server_muscle_analytics_snapshots_update_own on public.server_muscle_analytics_snapshots for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy analysis_job_logs_select_own on public.analysis_job_logs for select using (auth.uid() = user_id);
create policy analysis_job_logs_insert_own on public.analysis_job_logs for insert with check (auth.uid() = user_id);
create policy analysis_job_logs_update_own on public.analysis_job_logs for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create trigger analysis_runs_set_updated_at
before update on public.analysis_runs
for each row execute function public.set_updated_at();

create trigger server_muscle_analytics_snapshots_set_updated_at
before update on public.server_muscle_analytics_snapshots
for each row execute function public.set_updated_at();
