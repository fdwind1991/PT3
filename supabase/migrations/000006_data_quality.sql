create table if not exists public.data_quality_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  analysis_run_id uuid references public.analysis_runs(id),
  date_range_start date,
  date_range_end date,
  total_issues int default 0,
  blocking_issues int default 0,
  warning_issues int default 0,
  info_issues int default 0,
  score numeric,
  status text,
  summary text,
  created_at timestamptz default now(),
  constraint data_quality_reports_counts_check check (
    total_issues >= 0
    and blocking_issues >= 0
    and warning_issues >= 0
    and info_issues >= 0
  ),
  constraint data_quality_reports_score_check check (score is null or (score >= 0 and score <= 100)),
  constraint data_quality_reports_status_check check (status is null or status in (
    'clean',
    'warnings',
    'blocking_issues',
    'needs_review'
  ))
);

create table if not exists public.data_quality_issues (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  report_id uuid references public.data_quality_reports(id) on delete cascade,
  analysis_run_id uuid references public.analysis_runs(id),
  entity_type text not null,
  entity_id uuid,
  entity_client_id uuid,
  issue_type text not null,
  severity text not null,
  field_name text,
  detected_value text,
  expected_range text,
  message text not null,
  suggested_action text,
  resolved boolean default false,
  resolved_at timestamptz,
  created_at timestamptz default now(),
  constraint data_quality_issues_severity_check check (severity in ('info', 'warning', 'blocking'))
);

alter table public.data_quality_reports enable row level security;
alter table public.data_quality_issues enable row level security;

create policy data_quality_reports_select_own on public.data_quality_reports for select using (auth.uid() = user_id);
create policy data_quality_reports_insert_own on public.data_quality_reports for insert with check (auth.uid() = user_id);
create policy data_quality_reports_update_own on public.data_quality_reports for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy data_quality_issues_select_own on public.data_quality_issues for select using (auth.uid() = user_id);
create policy data_quality_issues_insert_own on public.data_quality_issues for insert with check (auth.uid() = user_id);
create policy data_quality_issues_update_own on public.data_quality_issues for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
