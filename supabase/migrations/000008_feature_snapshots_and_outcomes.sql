create table if not exists public.recommendation_outcomes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recommendation_audit_id uuid references public.recommendation_audits(id) on delete cascade,
  recommendation_id uuid,
  outcome_window text not null,
  performance_outcome text,
  fatigue_outcome text,
  soreness_outcome text,
  pain_outcome text,
  adherence_outcome text,
  composite_reward_score numeric,
  confidence numeric,
  label_explanation text,
  labeled_at timestamptz default now(),
  constraint recommendation_outcomes_window_check check (outcome_window in (
    'next_session',
    'next_48h',
    'next_7d',
    'next_microcycle',
    'next_mesocycle'
  )),
  constraint recommendation_outcomes_performance_check check (performance_outcome is null or performance_outcome in (
    'improved',
    'maintained',
    'declined',
    'insufficient_data'
  )),
  constraint recommendation_outcomes_fatigue_check check (fatigue_outcome is null or fatigue_outcome in (
    'low',
    'normal',
    'high',
    'excessive',
    'insufficient_data'
  )),
  constraint recommendation_outcomes_soreness_check check (soreness_outcome is null or soreness_outcome in (
    'productive',
    'excessive',
    'absent',
    'unknown'
  )),
  constraint recommendation_outcomes_pain_check check (pain_outcome is null or pain_outcome in (
    'none',
    'mild',
    'concerning',
    'severe',
    'unknown'
  )),
  constraint recommendation_outcomes_adherence_check check (adherence_outcome is null or adherence_outcome in (
    'completed',
    'partially_completed',
    'skipped',
    'modified',
    'unknown'
  )),
  constraint recommendation_outcomes_reward_check check (composite_reward_score is null or (composite_reward_score >= -100 and composite_reward_score <= 100)),
  constraint recommendation_outcomes_confidence_check check (confidence is null or (confidence >= 0 and confidence <= 1))
);

create table if not exists public.feature_snapshots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  analysis_run_id uuid references public.analysis_runs(id),
  snapshot_date date not null,
  feature_scope text not null,
  scope_id text,
  feature_schema_version text not null,
  features_json jsonb not null,
  source text not null,
  contains_healthkit_derived_data boolean default false,
  contains_personalization_data boolean default false,
  cloud_sync_allowed boolean default false,
  confidence numeric,
  created_at timestamptz default now(),
  unique(user_id, snapshot_date, feature_scope, scope_id, feature_schema_version),
  constraint feature_snapshots_scope_check check (feature_scope in (
    'user',
    'muscle',
    'exercise',
    'recovery',
    'cardio',
    'profile',
    'recommendation'
  )),
  constraint feature_snapshots_source_check check (source in (
    'server_analysis',
    'app_upload',
    'recompute'
  )),
  constraint feature_snapshots_healthkit_cloud_consent check (
    contains_healthkit_derived_data = false
    or cloud_sync_allowed = true
  ),
  constraint feature_snapshots_personalization_cloud_consent check (
    contains_personalization_data = false
    or cloud_sync_allowed = true
  ),
  constraint feature_snapshots_confidence_check check (confidence is null or (confidence >= 0 and confidence <= 1))
);

alter table public.recommendation_outcomes enable row level security;
alter table public.feature_snapshots enable row level security;

create policy recommendation_outcomes_select_own on public.recommendation_outcomes for select using (auth.uid() = user_id);
create policy recommendation_outcomes_insert_own on public.recommendation_outcomes for insert with check (auth.uid() = user_id);
create policy recommendation_outcomes_update_own on public.recommendation_outcomes for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy feature_snapshots_select_own on public.feature_snapshots for select using (auth.uid() = user_id);
create policy feature_snapshots_insert_own on public.feature_snapshots for insert with check (
  auth.uid() = user_id
  and (contains_healthkit_derived_data = false or cloud_sync_allowed = true)
  and (contains_personalization_data = false or cloud_sync_allowed = true)
);
create policy feature_snapshots_update_own on public.feature_snapshots for update using (auth.uid() = user_id) with check (
  auth.uid() = user_id
  and (contains_healthkit_derived_data = false or cloud_sync_allowed = true)
  and (contains_personalization_data = false or cloud_sync_allowed = true)
);
