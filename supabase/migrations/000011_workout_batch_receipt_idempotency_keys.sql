do $$
declare
  v_definition text;
begin
  select pg_get_functiondef('public.pt3_sync_workout_batch(jsonb)'::regprocedure)
  into v_definition;

  v_definition := replace(
    v_definition,
    'concat(v_idempotency_key, '':workoutSession:'', v_session_client_id, '':upsert'')',
    'concat(v_user_id, '':workoutSession:'', v_session_client_id, '':upsert'')'
  );
  v_definition := replace(
    v_definition,
    'concat(v_idempotency_key, '':workoutExercise:'', v_exercise_client_id, '':upsert'')',
    'concat(v_user_id, '':workoutExercise:'', v_exercise_client_id, '':upsert'')'
  );
  v_definition := replace(
    v_definition,
    'concat(v_idempotency_key, '':workoutSet:'', v_set_client_id, '':upsert'')',
    'concat(v_user_id, '':workoutSet:'', v_set_client_id, '':upsert'')'
  );

  execute v_definition;
end;
$$;
