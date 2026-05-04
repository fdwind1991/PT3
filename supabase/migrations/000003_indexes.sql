create index if not exists profiles_updated_at_idx on public.profiles(updated_at);
create index if not exists profiles_deleted_at_idx on public.profiles(deleted_at);

create index if not exists body_metric_snapshots_user_id_idx on public.body_metric_snapshots(user_id);
create index if not exists body_metric_snapshots_client_generated_id_idx on public.body_metric_snapshots(client_generated_id);
create index if not exists body_metric_snapshots_updated_at_idx on public.body_metric_snapshots(updated_at);
create index if not exists body_metric_snapshots_deleted_at_idx on public.body_metric_snapshots(deleted_at);

create index if not exists workout_sessions_user_id_idx on public.workout_sessions(user_id);
create index if not exists workout_sessions_client_generated_id_idx on public.workout_sessions(client_generated_id);
create index if not exists workout_sessions_updated_at_idx on public.workout_sessions(updated_at);
create index if not exists workout_sessions_deleted_at_idx on public.workout_sessions(deleted_at);
create index if not exists workout_sessions_user_started_at_idx on public.workout_sessions(user_id, started_at);

create index if not exists workout_exercises_user_id_idx on public.workout_exercises(user_id);
create index if not exists workout_exercises_client_generated_id_idx on public.workout_exercises(client_generated_id);
create index if not exists workout_exercises_updated_at_idx on public.workout_exercises(updated_at);
create index if not exists workout_exercises_deleted_at_idx on public.workout_exercises(deleted_at);
create index if not exists workout_exercises_user_session_client_idx on public.workout_exercises(user_id, session_client_id);

create index if not exists workout_sets_user_id_idx on public.workout_sets(user_id);
create index if not exists workout_sets_client_generated_id_idx on public.workout_sets(client_generated_id);
create index if not exists workout_sets_updated_at_idx on public.workout_sets(updated_at);
create index if not exists workout_sets_deleted_at_idx on public.workout_sets(deleted_at);
create index if not exists workout_sets_user_exercise_client_idx on public.workout_sets(user_id, workout_exercise_client_id);

create index if not exists recovery_metrics_user_id_idx on public.recovery_metrics(user_id);
create index if not exists recovery_metrics_client_generated_id_idx on public.recovery_metrics(client_generated_id);
create index if not exists recovery_metrics_updated_at_idx on public.recovery_metrics(updated_at);
create index if not exists recovery_metrics_deleted_at_idx on public.recovery_metrics(deleted_at);
create index if not exists recovery_metrics_user_metric_date_idx on public.recovery_metrics(user_id, metric_date);

create index if not exists muscle_analytics_snapshots_user_id_idx on public.muscle_analytics_snapshots(user_id);
create index if not exists muscle_analytics_snapshots_client_generated_id_idx on public.muscle_analytics_snapshots(client_generated_id);
create index if not exists muscle_analytics_snapshots_updated_at_idx on public.muscle_analytics_snapshots(updated_at);
create index if not exists muscle_analytics_snapshots_deleted_at_idx on public.muscle_analytics_snapshots(deleted_at);

create index if not exists coach_recommendations_user_id_idx on public.coach_recommendations(user_id);
create index if not exists coach_recommendations_client_generated_id_idx on public.coach_recommendations(client_generated_id);
create index if not exists coach_recommendations_updated_at_idx on public.coach_recommendations(updated_at);
create index if not exists coach_recommendations_deleted_at_idx on public.coach_recommendations(deleted_at);
create index if not exists coach_recommendations_user_created_at_idx on public.coach_recommendations(user_id, created_at);

create index if not exists daily_training_decisions_user_id_idx on public.daily_training_decisions(user_id);
create index if not exists daily_training_decisions_client_generated_id_idx on public.daily_training_decisions(client_generated_id);
create index if not exists daily_training_decisions_updated_at_idx on public.daily_training_decisions(updated_at);
create index if not exists daily_training_decisions_deleted_at_idx on public.daily_training_decisions(deleted_at);
create index if not exists daily_training_decisions_user_decision_date_idx on public.daily_training_decisions(user_id, decision_date);

create index if not exists cardio_prescriptions_user_id_idx on public.cardio_prescriptions(user_id);
create index if not exists cardio_prescriptions_client_generated_id_idx on public.cardio_prescriptions(client_generated_id);
create index if not exists cardio_prescriptions_updated_at_idx on public.cardio_prescriptions(updated_at);
create index if not exists cardio_prescriptions_deleted_at_idx on public.cardio_prescriptions(deleted_at);
create index if not exists cardio_prescriptions_user_prescription_date_idx on public.cardio_prescriptions(user_id, prescription_date);

create index if not exists personalization_model_states_user_id_idx on public.personalization_model_states(user_id);
create index if not exists personalization_model_states_updated_at_idx on public.personalization_model_states(updated_at);
create index if not exists personalization_model_states_deleted_at_idx on public.personalization_model_states(deleted_at);

create index if not exists sync_mutation_receipts_user_id_idx on public.sync_mutation_receipts(user_id);
create index if not exists sync_mutation_receipts_user_idempotency_key_idx on public.sync_mutation_receipts(user_id, idempotency_key);
