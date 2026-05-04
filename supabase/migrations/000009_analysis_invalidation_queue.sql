create table if not exists public.analytics_invalidation_queue (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  invalidation_type text not null,
  entity_type text,
  entity_id uuid,
  entity_client_id uuid,
  date_range_start date,
  date_range_end date,
  reason text,
  priority int default 100,
  status text not null default 'pending',
  attempt_count int default 0,
  next_attempt_at timestamptz,
  last_error text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  constraint analytics_invalidation_type_check check (invalidation_type in (
    'workout_changed',
    'set_changed',
    'body_metric_changed',
    'recovery_metric_changed',
    'exercise_seed_changed',
    'profile_changed',
    'recommendation_changed',
    'manual_recompute'
  )),
  constraint analytics_invalidation_status_check check (status in (
    'pending',
    'processing',
    'succeeded',
    'failed',
    'cancelled'
  )),
  constraint analytics_invalidation_attempt_count_check check (attempt_count >= 0)
);

alter table public.analytics_invalidation_queue enable row level security;

create policy analytics_invalidation_queue_select_own on public.analytics_invalidation_queue for select using (auth.uid() = user_id);
create policy analytics_invalidation_queue_insert_own on public.analytics_invalidation_queue for insert with check (auth.uid() = user_id);
create policy analytics_invalidation_queue_update_own on public.analytics_invalidation_queue for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create trigger analytics_invalidation_queue_set_updated_at
before update on public.analytics_invalidation_queue
for each row execute function public.set_updated_at();

create or replace function public.pt3_enqueue_analysis_invalidation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  queued_user_id uuid;
  queued_type text;
  queued_entity_type text;
  queued_entity_id uuid;
  queued_client_id uuid;
  range_start date;
  range_end date;
begin
  queued_user_id := new.user_id;
  queued_entity_id := new.id;
  queued_client_id := new.client_generated_id;
  queued_entity_type := tg_table_name;

  if tg_table_name = 'workout_sets' then
    queued_type := 'set_changed';
  elsif tg_table_name = 'body_metric_snapshots' then
    queued_type := 'body_metric_changed';
    range_start := new.measured_at::date;
    range_end := new.measured_at::date;
  elsif tg_table_name = 'recovery_metrics' then
    queued_type := 'recovery_metric_changed';
    range_start := new.metric_date;
    range_end := new.metric_date;
  elsif tg_table_name = 'coach_recommendations' then
    queued_type := 'recommendation_changed';
  else
    queued_type := 'workout_changed';
  end if;

  if tg_table_name = 'workout_sessions' then
    range_start := new.started_at::date;
    range_end := coalesce(new.ended_at::date, new.started_at::date);
  end if;

  insert into public.analytics_invalidation_queue (
    user_id,
    invalidation_type,
    entity_type,
    entity_id,
    entity_client_id,
    date_range_start,
    date_range_end,
    reason,
    priority
  ) values (
    queued_user_id,
    queued_type,
    queued_entity_type,
    queued_entity_id,
    queued_client_id,
    range_start,
    range_end,
    concat(tg_table_name, ' ', lower(tg_op), ' queued analysis invalidation'),
    case
      when queued_type in ('set_changed', 'workout_changed') then 100
      when queued_type = 'recommendation_changed' then 60
      else 50
    end
  );

  return new;
end;
$$;

create trigger workout_sessions_analysis_invalidation
after insert or update on public.workout_sessions
for each row execute function public.pt3_enqueue_analysis_invalidation();

create trigger workout_exercises_analysis_invalidation
after insert or update on public.workout_exercises
for each row execute function public.pt3_enqueue_analysis_invalidation();

create trigger workout_sets_analysis_invalidation
after insert or update on public.workout_sets
for each row execute function public.pt3_enqueue_analysis_invalidation();

create trigger recovery_metrics_analysis_invalidation
after insert or update on public.recovery_metrics
for each row execute function public.pt3_enqueue_analysis_invalidation();

create trigger body_metric_snapshots_analysis_invalidation
after insert or update on public.body_metric_snapshots
for each row execute function public.pt3_enqueue_analysis_invalidation();

create trigger coach_recommendations_analysis_invalidation
after insert or update on public.coach_recommendations
for each row execute function public.pt3_enqueue_analysis_invalidation();

create index if not exists analysis_runs_user_created_at_idx on public.analysis_runs(user_id, created_at desc);
create index if not exists analysis_runs_user_status_idx on public.analysis_runs(user_id, status);
create index if not exists analysis_runs_user_date_range_idx on public.analysis_runs(user_id, date_range_start, date_range_end);
create index if not exists analysis_runs_engine_science_idx on public.analysis_runs(engine_version, science_rule_version);
create index if not exists analysis_run_items_run_idx on public.analysis_run_items(analysis_run_id);
create index if not exists analysis_run_items_user_entity_idx on public.analysis_run_items(user_id, entity_type, entity_client_id);
create index if not exists server_muscle_analytics_user_range_idx on public.server_muscle_analytics_snapshots(user_id, date_range_start, date_range_end);
create index if not exists server_muscle_analytics_run_idx on public.server_muscle_analytics_snapshots(analysis_run_id);
create index if not exists server_muscle_analytics_engine_idx on public.server_muscle_analytics_snapshots(engine_version, science_rule_version);
create index if not exists data_quality_reports_user_created_at_idx on public.data_quality_reports(user_id, created_at desc);
create index if not exists data_quality_reports_run_idx on public.data_quality_reports(analysis_run_id);
create index if not exists data_quality_issues_report_idx on public.data_quality_issues(report_id);
create index if not exists data_quality_issues_type_severity_idx on public.data_quality_issues(issue_type, severity);
create index if not exists recommendation_audits_user_created_at_idx on public.recommendation_audits(user_id, created_at desc);
create index if not exists recommendation_audits_run_idx on public.recommendation_audits(analysis_run_id);
create index if not exists recommendation_audits_engine_idx on public.recommendation_audits(engine_version, science_rule_version);
create index if not exists recommendation_signals_audit_idx on public.recommendation_signals(recommendation_audit_id);
create index if not exists recommendation_guardrails_audit_idx on public.recommendation_guardrails(recommendation_audit_id);
create index if not exists recommendation_outcomes_audit_idx on public.recommendation_outcomes(recommendation_audit_id);
create index if not exists recommendation_outcomes_user_labeled_idx on public.recommendation_outcomes(user_id, labeled_at desc);
create index if not exists feature_snapshots_user_date_idx on public.feature_snapshots(user_id, snapshot_date desc);
create index if not exists feature_snapshots_scope_idx on public.feature_snapshots(user_id, feature_scope, scope_id);
create index if not exists analytics_invalidation_queue_user_status_idx on public.analytics_invalidation_queue(user_id, status);
create index if not exists analytics_invalidation_queue_status_priority_idx on public.analytics_invalidation_queue(status, priority desc, next_attempt_at);
create index if not exists analytics_invalidation_queue_entity_idx on public.analytics_invalidation_queue(user_id, entity_type, entity_client_id);
create index if not exists analysis_job_logs_user_created_at_idx on public.analysis_job_logs(user_id, created_at desc);
create index if not exists analysis_job_logs_run_idx on public.analysis_job_logs(analysis_run_id);
