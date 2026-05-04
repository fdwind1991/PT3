create table if not exists public.sync_batch_runs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  batch_id uuid not null,
  idempotency_key text not null,
  status text not null,
  entity_count int default 0,
  session_count int default 0,
  exercise_count int default 0,
  set_count int default 0,
  started_at timestamptz,
  finished_at timestamptz,
  duration_ms int,
  error_code text,
  error_message text,
  request_hash text,
  response_hash text,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  constraint sync_batch_runs_status_check check (status in ('received', 'processing', 'succeeded', 'failed', 'duplicate')),
  constraint sync_batch_runs_entity_count_check check (entity_count >= 0),
  constraint sync_batch_runs_session_count_check check (session_count >= 0),
  constraint sync_batch_runs_exercise_count_check check (exercise_count >= 0),
  constraint sync_batch_runs_set_count_check check (set_count >= 0),
  unique(user_id, idempotency_key)
);

create table if not exists public.sync_entity_mappings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  entity_type text not null,
  client_generated_id uuid not null,
  remote_id uuid not null,
  first_seen_batch_id uuid,
  last_seen_batch_id uuid,
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  unique(user_id, entity_type, client_generated_id)
);

create table if not exists public.sync_error_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  batch_id uuid,
  entity_type text,
  entity_client_id uuid,
  error_scope text not null,
  error_code text,
  error_message text,
  retryable boolean default false,
  created_at timestamptz default now(),
  constraint sync_error_logs_scope_check check (error_scope in ('validation', 'auth', 'rls', 'database', 'mapping', 'idempotency', 'unknown'))
);

create table if not exists public.sync_batch_entities (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  batch_id uuid not null,
  entity_type text not null,
  entity_client_id uuid not null,
  operation text not null,
  status text not null,
  remote_id uuid,
  error_code text,
  error_message text,
  created_at timestamptz default now(),
  constraint sync_batch_entities_status_check check (status in ('pending', 'applied', 'skipped_duplicate', 'failed')),
  unique(user_id, batch_id, entity_type, entity_client_id, operation)
);

alter table public.sync_batch_runs enable row level security;
alter table public.sync_entity_mappings enable row level security;
alter table public.sync_error_logs enable row level security;
alter table public.sync_batch_entities enable row level security;

create policy sync_batch_runs_select_own on public.sync_batch_runs for select using (auth.uid() = user_id);
create policy sync_batch_runs_insert_own on public.sync_batch_runs for insert with check (auth.uid() = user_id);
create policy sync_batch_runs_update_own on public.sync_batch_runs for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy sync_entity_mappings_select_own on public.sync_entity_mappings for select using (auth.uid() = user_id);
create policy sync_entity_mappings_insert_own on public.sync_entity_mappings for insert with check (auth.uid() = user_id);
create policy sync_entity_mappings_update_own on public.sync_entity_mappings for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy sync_error_logs_select_own on public.sync_error_logs for select using (auth.uid() = user_id);
create policy sync_error_logs_insert_own on public.sync_error_logs for insert with check (auth.uid() = user_id);
create policy sync_error_logs_update_own on public.sync_error_logs for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy sync_batch_entities_select_own on public.sync_batch_entities for select using (auth.uid() = user_id);
create policy sync_batch_entities_insert_own on public.sync_batch_entities for insert with check (auth.uid() = user_id);
create policy sync_batch_entities_update_own on public.sync_batch_entities for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create trigger sync_batch_runs_set_updated_at
before update on public.sync_batch_runs
for each row execute function public.set_updated_at();

create trigger sync_entity_mappings_set_updated_at
before update on public.sync_entity_mappings
for each row execute function public.set_updated_at();

create index if not exists sync_batch_runs_user_idempotency_idx on public.sync_batch_runs(user_id, idempotency_key);
create index if not exists sync_batch_runs_user_status_created_idx on public.sync_batch_runs(user_id, status, created_at desc);
create index if not exists sync_entity_mappings_lookup_idx on public.sync_entity_mappings(user_id, entity_type, client_generated_id);
create index if not exists sync_error_logs_user_created_idx on public.sync_error_logs(user_id, created_at desc);
create index if not exists sync_batch_entities_user_batch_idx on public.sync_batch_entities(user_id, batch_id);
create index if not exists sync_batch_entities_user_entity_idx on public.sync_batch_entities(user_id, entity_type, entity_client_id);

create or replace function public.pt3_sync_workout_batch_failed_response(
  p_user_id uuid,
  p_batch_id uuid,
  p_idempotency_key text,
  p_error_scope text,
  p_error_code text,
  p_error_message text,
  p_retryable boolean default false
)
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
begin
  if p_user_id is not null and p_batch_id is not null and p_idempotency_key is not null then
    insert into public.sync_batch_runs (
      user_id,
      batch_id,
      idempotency_key,
      status,
      started_at,
      finished_at,
      error_code,
      error_message
    )
    values (
      p_user_id,
      p_batch_id,
      p_idempotency_key,
      'failed',
      now(),
      now(),
      p_error_code,
      p_error_message
    )
    on conflict (user_id, idempotency_key)
    do update set
      status = 'failed',
      finished_at = now(),
      error_code = excluded.error_code,
      error_message = excluded.error_message;

    insert into public.sync_error_logs (
      user_id,
      batch_id,
      error_scope,
      error_code,
      error_message,
      retryable
    )
    values (
      p_user_id,
      p_batch_id,
      p_error_scope,
      p_error_code,
      p_error_message,
      p_retryable
    );
  end if;

  return jsonb_build_object(
    'status', 'failed',
    'batchId', p_batch_id,
    'remoteMappings', '[]'::jsonb,
    'invalidationsCreated', 0,
    'warnings', '[]'::jsonb,
    'errors', jsonb_build_array(jsonb_build_object(
      'scope', p_error_scope,
      'code', p_error_code,
      'message', p_error_message,
      'retryable', p_retryable
    ))
  );
end;
$$;

create or replace function public.pt3_sync_workout_batch(payload jsonb)
returns jsonb
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
  v_batch_id uuid;
  v_idempotency_key text;
  v_device_id text;
  v_session jsonb;
  v_exercises jsonb := '[]'::jsonb;
  v_sets jsonb := '[]'::jsonb;
  v_existing_status text;
  v_started_at timestamptz := clock_timestamp();
  v_session_client_id uuid;
  v_session_remote_id uuid;
  v_exercise jsonb;
  v_set jsonb;
  v_exercise_client_id uuid;
  v_exercise_remote_id uuid;
  v_set_client_id uuid;
  v_set_remote_id uuid;
  v_parent_exercise_client_id uuid;
  v_entity_count int := 0;
  v_exercise_count int := 0;
  v_set_count int := 0;
  v_invalidations_before int := 0;
  v_invalidations_after int := 0;
  v_invalidations_created int := 0;
  v_warnings jsonb := '[]'::jsonb;
  v_errors jsonb := '[]'::jsonb;
  v_mappings jsonb := '[]'::jsonb;
  v_response jsonb;
  v_updated_at timestamptz;
begin
  if v_user_id is null then
    return jsonb_build_object(
      'status', 'failed',
      'batchId', null,
      'remoteMappings', '[]'::jsonb,
      'invalidationsCreated', 0,
      'warnings', '[]'::jsonb,
      'errors', jsonb_build_array(jsonb_build_object(
        'scope', 'auth',
        'code', 'auth_required',
        'message', 'Authenticated Supabase user is required.',
        'retryable', false
      ))
    );
  end if;

  if payload is null or jsonb_typeof(payload) <> 'object' then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      null,
      null,
      'validation',
      'invalid_payload',
      'Workout batch payload must be a JSON object.',
      false
    );
  end if;

  if nullif(payload->>'batchId', '') is null then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      null,
      null,
      'validation',
      'missing_batch_id',
      'Workout batch payload is missing batchId.',
      false
    );
  end if;
  v_batch_id := (payload->>'batchId')::uuid;

  if nullif(payload->>'idempotencyKey', '') is null then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      v_batch_id,
      null,
      'validation',
      'missing_idempotency_key',
      'Workout batch payload is missing idempotencyKey.',
      false
    );
  end if;
  v_idempotency_key := payload->>'idempotencyKey';
  v_device_id := nullif(payload->>'deviceId', '');

  if payload ? 'user_id' and payload->>'user_id' <> v_user_id::text then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      v_batch_id,
      v_idempotency_key,
      'auth',
      'payload_user_mismatch',
      'Payload user_id does not match authenticated user.',
      false
    );
  end if;

  if payload ? 'userId' and payload->>'userId' <> v_user_id::text then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      v_batch_id,
      v_idempotency_key,
      'auth',
      'payload_user_mismatch',
      'Payload userId does not match authenticated user.',
      false
    );
  end if;

  select status into v_existing_status
  from public.sync_batch_runs
  where user_id = v_user_id and idempotency_key = v_idempotency_key
  limit 1;

  if v_existing_status in ('succeeded', 'duplicate') then
    update public.sync_batch_runs
    set status = 'duplicate',
        finished_at = now()
    where user_id = v_user_id and idempotency_key = v_idempotency_key;

    select coalesce(jsonb_agg(jsonb_build_object(
      'entityType', entity_type,
      'clientGeneratedId', client_generated_id,
      'remoteId', remote_id,
      'updatedAt', updated_at
    )), '[]'::jsonb)
    into v_mappings
    from public.sync_entity_mappings
    where user_id = v_user_id
      and (first_seen_batch_id = v_batch_id or last_seen_batch_id = v_batch_id);

    return jsonb_build_object(
      'status', 'duplicate',
      'batchId', v_batch_id,
      'remoteMappings', coalesce(v_mappings, '[]'::jsonb),
      'invalidationsCreated', 0,
      'warnings', jsonb_build_array(jsonb_build_object(
        'code', 'duplicate_batch',
        'message', 'Batch idempotency key was already processed.'
      )),
      'errors', '[]'::jsonb
    );
  end if;

  v_session := payload->'session';
  if v_session is null or jsonb_typeof(v_session) <> 'object' then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      v_batch_id,
      v_idempotency_key,
      'validation',
      'missing_session',
      'Workout batch is missing session.',
      false
    );
  end if;

  if v_session ? 'user_id' and v_session->>'user_id' <> v_user_id::text then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      v_batch_id,
      v_idempotency_key,
      'auth',
      'session_user_mismatch',
      'Session user_id does not match authenticated user.',
      false
    );
  end if;

  if nullif(v_session->>'client_generated_id', '') is null then
    return public.pt3_sync_workout_batch_failed_response(
      v_user_id,
      v_batch_id,
      v_idempotency_key,
      'validation',
      'missing_session_client_id',
      'Workout session is missing client_generated_id.',
      false
    );
  end if;
  v_session_client_id := (v_session->>'client_generated_id')::uuid;

  v_exercises := coalesce(payload->'exercises', '[]'::jsonb);
  v_sets := coalesce(payload->'sets', '[]'::jsonb);
  v_exercise_count := jsonb_array_length(v_exercises);
  v_set_count := jsonb_array_length(v_sets);
  v_entity_count := 1 + v_exercise_count + v_set_count;

  for v_exercise in select value from jsonb_array_elements(v_exercises) loop
    if nullif(v_exercise->>'client_generated_id', '') is null then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'validation', 'missing_exercise_client_id', 'Workout exercise is missing client_generated_id.', false);
    end if;
    if nullif(v_exercise->>'exercise_id', '') is null then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'validation', 'missing_exercise_id', 'Workout exercise is missing exercise_id.', false);
    end if;
    if v_exercise ? 'user_id' and v_exercise->>'user_id' <> v_user_id::text then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'auth', 'exercise_user_mismatch', 'Exercise user_id does not match authenticated user.', false);
    end if;
  end loop;

  for v_set in select value from jsonb_array_elements(v_sets) loop
    if nullif(v_set->>'client_generated_id', '') is null then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'validation', 'missing_set_client_id', 'Workout set is missing client_generated_id.', false);
    end if;
    if nullif(v_set->>'workout_exercise_client_id', '') is null then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'validation', 'missing_set_parent_exercise', 'Workout set is missing workout_exercise_client_id.', false);
    end if;
    if v_set ? 'user_id' and v_set->>'user_id' <> v_user_id::text then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'auth', 'set_user_mismatch', 'Set user_id does not match authenticated user.', false);
    end if;
    if v_set ? 'reps' and (v_set->>'reps')::int < 0 then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'validation', 'negative_reps', 'Workout set reps cannot be negative.', false);
    end if;
    if v_set ? 'load_kg' and (v_set->>'load_kg')::numeric < 0 then
      return public.pt3_sync_workout_batch_failed_response(v_user_id, v_batch_id, v_idempotency_key, 'validation', 'negative_load', 'Workout set loadKg cannot be negative.', false);
    end if;
    if v_set ? 'reps' and (v_set->>'reps')::int > 100 then
      v_warnings := v_warnings || jsonb_build_array(jsonb_build_object('code', 'high_reps', 'message', 'Workout set reps are unusually high.'));
    end if;
    if v_set ? 'load_kg' and (v_set->>'load_kg')::numeric > 1000 then
      v_warnings := v_warnings || jsonb_build_array(jsonb_build_object('code', 'high_load', 'message', 'Workout set load is unusually high.'));
    end if;
    if v_set ? 'rir' and ((v_set->>'rir')::numeric < 0 or (v_set->>'rir')::numeric > 10) then
      v_warnings := v_warnings || jsonb_build_array(jsonb_build_object('code', 'rir_out_of_range', 'message', 'Workout set RIR is outside 0...10.'));
    end if;
    if v_set ? 'rpe' and ((v_set->>'rpe')::numeric < 0 or (v_set->>'rpe')::numeric > 10) then
      v_warnings := v_warnings || jsonb_build_array(jsonb_build_object('code', 'rpe_out_of_range', 'message', 'Workout set RPE is outside 0...10.'));
    end if;
    if v_set ? 'pain_score' and (v_set->>'pain_score')::numeric > 7 then
      v_warnings := v_warnings || jsonb_build_array(jsonb_build_object('code', 'high_pain_score', 'message', 'Workout set pain score is high.'));
    end if;
  end loop;

  if v_session ? 'ended_at'
    and v_session ? 'started_at'
    and extract(epoch from ((v_session->>'ended_at')::timestamptz - (v_session->>'started_at')::timestamptz)) > 18000
  then
    v_warnings := v_warnings || jsonb_build_array(jsonb_build_object('code', 'long_session_duration', 'message', 'Workout session duration is over five hours.'));
  end if;

  insert into public.sync_batch_runs (
    user_id,
    batch_id,
    idempotency_key,
    status,
    entity_count,
    session_count,
    exercise_count,
    set_count,
    started_at,
    request_hash
  )
  values (
    v_user_id,
    v_batch_id,
    v_idempotency_key,
    'processing',
    v_entity_count,
    1,
    v_exercise_count,
    v_set_count,
    v_started_at,
    md5(payload::text)
  )
  on conflict (user_id, idempotency_key)
  do update set
    status = 'processing',
    entity_count = excluded.entity_count,
    session_count = excluded.session_count,
    exercise_count = excluded.exercise_count,
    set_count = excluded.set_count,
    started_at = excluded.started_at,
    finished_at = null,
    error_code = null,
    error_message = null,
    request_hash = excluded.request_hash;

  select count(*) into v_invalidations_before
  from public.analytics_invalidation_queue
  where user_id = v_user_id;

  begin
    insert into public.workout_sessions (
      user_id,
      client_generated_id,
      plan_id,
      day_type,
      training_type,
      started_at,
      ended_at,
      readiness_score,
      recovery_score,
      neuromuscular_fatigue_score,
      source,
      session_rpe,
      notes,
      sync_status,
      device_id,
      deleted_at
    )
    values (
      v_user_id,
      v_session_client_id,
      nullif(v_session->>'plan_id', '')::uuid,
      coalesce(v_session->>'day_type', 'unknown'),
      nullif(v_session->>'training_type', ''),
      (v_session->>'started_at')::timestamptz,
      nullif(v_session->>'ended_at', '')::timestamptz,
      nullif(v_session->>'readiness_score', '')::numeric,
      nullif(v_session->>'recovery_score', '')::numeric,
      nullif(v_session->>'neuromuscular_fatigue_score', '')::numeric,
      coalesce(v_session->>'source', 'iPhone'),
      nullif(v_session->>'session_rpe', '')::numeric,
      coalesce(v_session->>'notes', ''),
      'synced',
      coalesce(nullif(v_session->>'device_id', ''), v_device_id),
      nullif(v_session->>'deleted_at', '')::timestamptz
    )
    on conflict (user_id, client_generated_id)
    do update set
      plan_id = excluded.plan_id,
      day_type = excluded.day_type,
      training_type = excluded.training_type,
      started_at = excluded.started_at,
      ended_at = excluded.ended_at,
      readiness_score = excluded.readiness_score,
      recovery_score = excluded.recovery_score,
      neuromuscular_fatigue_score = excluded.neuromuscular_fatigue_score,
      source = excluded.source,
      session_rpe = excluded.session_rpe,
      notes = excluded.notes,
      sync_status = excluded.sync_status,
      device_id = excluded.device_id,
      deleted_at = excluded.deleted_at
    returning id, updated_at into v_session_remote_id, v_updated_at;

    insert into public.sync_entity_mappings (
      user_id,
      entity_type,
      client_generated_id,
      remote_id,
      first_seen_batch_id,
      last_seen_batch_id
    )
    values (
      v_user_id,
      'workoutSession',
      v_session_client_id,
      v_session_remote_id,
      v_batch_id,
      v_batch_id
    )
    on conflict (user_id, entity_type, client_generated_id)
    do update set
      remote_id = excluded.remote_id,
      last_seen_batch_id = excluded.last_seen_batch_id;

    insert into public.sync_batch_entities (
      user_id,
      batch_id,
      entity_type,
      entity_client_id,
      operation,
      status,
      remote_id
    )
    values (v_user_id, v_batch_id, 'workoutSession', v_session_client_id, 'upsert', 'applied', v_session_remote_id)
    on conflict (user_id, batch_id, entity_type, entity_client_id, operation)
    do update set status = 'applied', remote_id = excluded.remote_id, error_code = null, error_message = null;

    insert into public.sync_mutation_receipts (
      user_id,
      client_mutation_id,
      idempotency_key,
      entity_type,
      entity_client_id,
      operation,
      applied_at,
      result_status
    )
    values (v_user_id, gen_random_uuid(), concat(v_idempotency_key, ':workoutSession:', v_session_client_id, ':upsert'), 'workoutSession', v_session_client_id, 'upsert', now(), 'applied')
    on conflict (user_id, idempotency_key)
    do update set applied_at = excluded.applied_at, result_status = excluded.result_status;

    v_mappings := v_mappings || jsonb_build_array(jsonb_build_object(
      'entityType', 'workoutSession',
      'clientGeneratedId', v_session_client_id,
      'remoteId', v_session_remote_id,
      'updatedAt', v_updated_at
    ));

    for v_exercise in select value from jsonb_array_elements(v_exercises) loop
      v_exercise_client_id := (v_exercise->>'client_generated_id')::uuid;

      insert into public.workout_exercises (
        user_id,
        client_generated_id,
        session_client_id,
        workout_session_id,
        exercise_id,
        exercise_name,
        exercise_order,
        target_sets,
        target_rep_min,
        target_rep_max,
        target_rir,
        notes,
        deleted_at
      )
      values (
        v_user_id,
        v_exercise_client_id,
        v_session_client_id,
        v_session_remote_id,
        v_exercise->>'exercise_id',
        nullif(v_exercise->>'exercise_name', ''),
        coalesce(nullif(v_exercise->>'exercise_order', '')::int, 0),
        nullif(v_exercise->>'target_sets', '')::int,
        nullif(v_exercise->>'target_rep_min', '')::int,
        nullif(v_exercise->>'target_rep_max', '')::int,
        nullif(v_exercise->>'target_rir', '')::numeric,
        coalesce(v_exercise->>'notes', ''),
        nullif(v_exercise->>'deleted_at', '')::timestamptz
      )
      on conflict (user_id, client_generated_id)
      do update set
        session_client_id = excluded.session_client_id,
        workout_session_id = excluded.workout_session_id,
        exercise_id = excluded.exercise_id,
        exercise_name = excluded.exercise_name,
        exercise_order = excluded.exercise_order,
        target_sets = excluded.target_sets,
        target_rep_min = excluded.target_rep_min,
        target_rep_max = excluded.target_rep_max,
        target_rir = excluded.target_rir,
        notes = excluded.notes,
        deleted_at = excluded.deleted_at
      returning id, updated_at into v_exercise_remote_id, v_updated_at;

      insert into public.sync_entity_mappings (user_id, entity_type, client_generated_id, remote_id, first_seen_batch_id, last_seen_batch_id)
      values (v_user_id, 'workoutExercise', v_exercise_client_id, v_exercise_remote_id, v_batch_id, v_batch_id)
      on conflict (user_id, entity_type, client_generated_id)
      do update set remote_id = excluded.remote_id, last_seen_batch_id = excluded.last_seen_batch_id;

      insert into public.sync_batch_entities (user_id, batch_id, entity_type, entity_client_id, operation, status, remote_id)
      values (v_user_id, v_batch_id, 'workoutExercise', v_exercise_client_id, 'upsert', 'applied', v_exercise_remote_id)
      on conflict (user_id, batch_id, entity_type, entity_client_id, operation)
      do update set status = 'applied', remote_id = excluded.remote_id, error_code = null, error_message = null;

      insert into public.sync_mutation_receipts (user_id, client_mutation_id, idempotency_key, entity_type, entity_client_id, operation, applied_at, result_status)
      values (v_user_id, gen_random_uuid(), concat(v_idempotency_key, ':workoutExercise:', v_exercise_client_id, ':upsert'), 'workoutExercise', v_exercise_client_id, 'upsert', now(), 'applied')
      on conflict (user_id, idempotency_key)
      do update set applied_at = excluded.applied_at, result_status = excluded.result_status;

      v_mappings := v_mappings || jsonb_build_array(jsonb_build_object(
        'entityType', 'workoutExercise',
        'clientGeneratedId', v_exercise_client_id,
        'remoteId', v_exercise_remote_id,
        'updatedAt', v_updated_at
      ));
    end loop;

    for v_set in select value from jsonb_array_elements(v_sets) loop
      v_set_client_id := (v_set->>'client_generated_id')::uuid;
      v_parent_exercise_client_id := (v_set->>'workout_exercise_client_id')::uuid;

      select remote_id into v_exercise_remote_id
      from public.sync_entity_mappings
      where user_id = v_user_id
        and entity_type = 'workoutExercise'
        and client_generated_id = v_parent_exercise_client_id;

      if v_exercise_remote_id is null then
        raise exception 'Missing remote exercise mapping for set parent %', v_parent_exercise_client_id
          using errcode = 'PT3MP';
      end if;

      insert into public.workout_sets (
        user_id,
        client_generated_id,
        workout_exercise_client_id,
        workout_exercise_id,
        set_number,
        set_type,
        load_kg,
        reps,
        target_reps,
        rir,
        rpe,
        tempo_eccentric,
        tempo_pause_lengthened,
        tempo_concentric,
        tempo_pause_shortened,
        rest_seconds,
        completed_at,
        is_pr,
        estimated_one_rep_max,
        volume_load,
        effective_reps_estimate,
        pain_score,
        technique_score,
        rom_quality_score,
        perceived_joint_stress,
        form_breakdown,
        deleted_at
      )
      values (
        v_user_id,
        v_set_client_id,
        v_parent_exercise_client_id,
        v_exercise_remote_id,
        coalesce(nullif(v_set->>'set_number', '')::int, 0),
        nullif(v_set->>'set_type', ''),
        nullif(v_set->>'load_kg', '')::numeric,
        nullif(v_set->>'reps', '')::int,
        nullif(v_set->>'target_reps', '')::int,
        nullif(v_set->>'rir', '')::numeric,
        nullif(v_set->>'rpe', '')::numeric,
        nullif(v_set->>'tempo_eccentric', '')::numeric,
        nullif(v_set->>'tempo_pause_lengthened', '')::numeric,
        nullif(v_set->>'tempo_concentric', '')::numeric,
        nullif(v_set->>'tempo_pause_shortened', '')::numeric,
        nullif(v_set->>'rest_seconds', '')::int,
        nullif(v_set->>'completed_at', '')::timestamptz,
        coalesce(nullif(v_set->>'is_pr', '')::boolean, false),
        nullif(v_set->>'estimated_one_rep_max', '')::numeric,
        nullif(v_set->>'volume_load', '')::numeric,
        nullif(v_set->>'effective_reps_estimate', '')::numeric,
        nullif(v_set->>'pain_score', '')::numeric,
        nullif(v_set->>'technique_score', '')::numeric,
        nullif(v_set->>'rom_quality_score', '')::numeric,
        nullif(v_set->>'perceived_joint_stress', '')::numeric,
        coalesce(nullif(v_set->>'form_breakdown', '')::boolean, false),
        nullif(v_set->>'deleted_at', '')::timestamptz
      )
      on conflict (user_id, client_generated_id)
      do update set
        workout_exercise_client_id = excluded.workout_exercise_client_id,
        workout_exercise_id = excluded.workout_exercise_id,
        set_number = excluded.set_number,
        set_type = excluded.set_type,
        load_kg = excluded.load_kg,
        reps = excluded.reps,
        target_reps = excluded.target_reps,
        rir = excluded.rir,
        rpe = excluded.rpe,
        tempo_eccentric = excluded.tempo_eccentric,
        tempo_pause_lengthened = excluded.tempo_pause_lengthened,
        tempo_concentric = excluded.tempo_concentric,
        tempo_pause_shortened = excluded.tempo_pause_shortened,
        rest_seconds = excluded.rest_seconds,
        completed_at = excluded.completed_at,
        is_pr = excluded.is_pr,
        estimated_one_rep_max = excluded.estimated_one_rep_max,
        volume_load = excluded.volume_load,
        effective_reps_estimate = excluded.effective_reps_estimate,
        pain_score = excluded.pain_score,
        technique_score = excluded.technique_score,
        rom_quality_score = excluded.rom_quality_score,
        perceived_joint_stress = excluded.perceived_joint_stress,
        form_breakdown = excluded.form_breakdown,
        deleted_at = excluded.deleted_at
      returning id, updated_at into v_set_remote_id, v_updated_at;

      insert into public.sync_entity_mappings (user_id, entity_type, client_generated_id, remote_id, first_seen_batch_id, last_seen_batch_id)
      values (v_user_id, 'workoutSet', v_set_client_id, v_set_remote_id, v_batch_id, v_batch_id)
      on conflict (user_id, entity_type, client_generated_id)
      do update set remote_id = excluded.remote_id, last_seen_batch_id = excluded.last_seen_batch_id;

      insert into public.sync_batch_entities (user_id, batch_id, entity_type, entity_client_id, operation, status, remote_id)
      values (v_user_id, v_batch_id, 'workoutSet', v_set_client_id, 'upsert', 'applied', v_set_remote_id)
      on conflict (user_id, batch_id, entity_type, entity_client_id, operation)
      do update set status = 'applied', remote_id = excluded.remote_id, error_code = null, error_message = null;

      insert into public.sync_mutation_receipts (user_id, client_mutation_id, idempotency_key, entity_type, entity_client_id, operation, applied_at, result_status)
      values (v_user_id, gen_random_uuid(), concat(v_idempotency_key, ':workoutSet:', v_set_client_id, ':upsert'), 'workoutSet', v_set_client_id, 'upsert', now(), 'applied')
      on conflict (user_id, idempotency_key)
      do update set applied_at = excluded.applied_at, result_status = excluded.result_status;

      v_mappings := v_mappings || jsonb_build_array(jsonb_build_object(
        'entityType', 'workoutSet',
        'clientGeneratedId', v_set_client_id,
        'remoteId', v_set_remote_id,
        'updatedAt', v_updated_at
      ));
    end loop;

    insert into public.sync_mutation_receipts (
      user_id,
      client_mutation_id,
      idempotency_key,
      entity_type,
      entity_client_id,
      operation,
      applied_at,
      result_status
    )
    values (v_user_id, v_batch_id, v_idempotency_key, 'workoutBatch', v_session_client_id, 'upsert', now(), 'applied')
    on conflict (user_id, idempotency_key)
    do update set applied_at = excluded.applied_at, result_status = excluded.result_status;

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
    )
    values (
      v_user_id,
      'workout_changed',
      'workout_batch',
      v_session_remote_id,
      v_session_client_id,
      (v_session->>'started_at')::date,
      coalesce(nullif(v_session->>'ended_at', '')::date, (v_session->>'started_at')::date),
      'Transactional workout batch sync succeeded',
      100
    );

  exception when others then
    update public.sync_batch_runs
    set status = 'failed',
        finished_at = clock_timestamp(),
        duration_ms = (extract(epoch from (clock_timestamp() - v_started_at)) * 1000)::int,
        error_code = sqlstate,
        error_message = 'Transactional workout batch failed.'
    where user_id = v_user_id and idempotency_key = v_idempotency_key;

    insert into public.sync_error_logs (
      user_id,
      batch_id,
      error_scope,
      error_code,
      error_message,
      retryable
    )
    values (
      v_user_id,
      v_batch_id,
      case when sqlstate = 'PT3MP' then 'mapping' else 'database' end,
      sqlstate,
      'Transactional workout batch failed.',
      sqlstate <> 'PT3MP'
    );

    return jsonb_build_object(
      'status', 'failed',
      'batchId', v_batch_id,
      'remoteMappings', '[]'::jsonb,
      'invalidationsCreated', 0,
      'warnings', v_warnings,
      'errors', jsonb_build_array(jsonb_build_object(
        'scope', case when sqlstate = 'PT3MP' then 'mapping' else 'database' end,
        'code', sqlstate,
        'message', 'Transactional workout batch failed.',
        'retryable', sqlstate <> 'PT3MP'
      ))
    );
  end;

  select count(*) into v_invalidations_after
  from public.analytics_invalidation_queue
  where user_id = v_user_id;
  v_invalidations_created := greatest(0, v_invalidations_after - v_invalidations_before);

  v_response := jsonb_build_object(
    'status', 'succeeded',
    'batchId', v_batch_id,
    'remoteMappings', v_mappings,
    'invalidationsCreated', v_invalidations_created,
    'warnings', v_warnings,
    'errors', v_errors
  );

  update public.sync_batch_runs
  set status = 'succeeded',
      finished_at = clock_timestamp(),
      duration_ms = (extract(epoch from (clock_timestamp() - v_started_at)) * 1000)::int,
      response_hash = md5(v_response::text)
  where user_id = v_user_id and idempotency_key = v_idempotency_key;

  return v_response;
end;
$$;
