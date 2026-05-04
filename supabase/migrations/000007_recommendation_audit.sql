create table if not exists public.recommendation_audits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recommendation_id uuid,
  recommendation_client_id uuid,
  analysis_run_id uuid references public.analysis_runs(id),
  recommendation_type text,
  title text,
  action text,
  confidence numeric,
  evidence_grade text,
  engine_version text,
  science_rule_version text,
  input_data_hash text,
  output_hash text,
  audit_status text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  constraint recommendation_audits_confidence_check check (confidence is null or (confidence >= 0 and confidence <= 1)),
  constraint recommendation_audits_status_check check (audit_status is null or audit_status in (
    'valid',
    'warning',
    'guardrail_violation',
    'insufficient_data',
    'stale'
  ))
);

create table if not exists public.recommendation_signals (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recommendation_audit_id uuid references public.recommendation_audits(id) on delete cascade,
  signal_type text not null,
  signal_key text not null,
  signal_value text,
  weight numeric,
  confidence numeric,
  explanation text,
  created_at timestamptz default now(),
  constraint recommendation_signals_confidence_check check (confidence is null or (confidence >= 0 and confidence <= 1))
);

create table if not exists public.recommendation_guardrails (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recommendation_audit_id uuid references public.recommendation_audits(id) on delete cascade,
  guardrail_key text not null,
  guardrail_status text not null,
  message text,
  created_at timestamptz default now(),
  constraint recommendation_guardrails_status_check check (guardrail_status in (
    'passed',
    'warning',
    'blocked'
  ))
);

alter table public.recommendation_audits enable row level security;
alter table public.recommendation_signals enable row level security;
alter table public.recommendation_guardrails enable row level security;

create policy recommendation_audits_select_own on public.recommendation_audits for select using (auth.uid() = user_id);
create policy recommendation_audits_insert_own on public.recommendation_audits for insert with check (auth.uid() = user_id);
create policy recommendation_audits_update_own on public.recommendation_audits for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy recommendation_signals_select_own on public.recommendation_signals for select using (auth.uid() = user_id);
create policy recommendation_signals_insert_own on public.recommendation_signals for insert with check (auth.uid() = user_id);
create policy recommendation_signals_update_own on public.recommendation_signals for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy recommendation_guardrails_select_own on public.recommendation_guardrails for select using (auth.uid() = user_id);
create policy recommendation_guardrails_insert_own on public.recommendation_guardrails for insert with check (auth.uid() = user_id);
create policy recommendation_guardrails_update_own on public.recommendation_guardrails for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create trigger recommendation_audits_set_updated_at
before update on public.recommendation_audits
for each row execute function public.set_updated_at();
