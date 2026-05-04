alter table public.profiles enable row level security;
alter table public.body_metric_snapshots enable row level security;
alter table public.workout_sessions enable row level security;
alter table public.workout_exercises enable row level security;
alter table public.workout_sets enable row level security;
alter table public.recovery_metrics enable row level security;
alter table public.muscle_analytics_snapshots enable row level security;
alter table public.coach_recommendations enable row level security;
alter table public.daily_training_decisions enable row level security;
alter table public.cardio_prescriptions enable row level security;
alter table public.personalization_model_states enable row level security;
alter table public.sync_mutation_receipts enable row level security;

create policy profiles_select_own on public.profiles for select using (auth.uid() = id);
create policy profiles_insert_own on public.profiles for insert with check (auth.uid() = id);
create policy profiles_update_own on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);

create policy body_metric_snapshots_select_own on public.body_metric_snapshots for select using (auth.uid() = user_id);
create policy body_metric_snapshots_insert_own on public.body_metric_snapshots for insert with check (auth.uid() = user_id);
create policy body_metric_snapshots_update_own on public.body_metric_snapshots for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy workout_sessions_select_own on public.workout_sessions for select using (auth.uid() = user_id);
create policy workout_sessions_insert_own on public.workout_sessions for insert with check (auth.uid() = user_id);
create policy workout_sessions_update_own on public.workout_sessions for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy workout_exercises_select_own on public.workout_exercises for select using (auth.uid() = user_id);
create policy workout_exercises_insert_own on public.workout_exercises for insert with check (auth.uid() = user_id);
create policy workout_exercises_update_own on public.workout_exercises for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy workout_sets_select_own on public.workout_sets for select using (auth.uid() = user_id);
create policy workout_sets_insert_own on public.workout_sets for insert with check (auth.uid() = user_id);
create policy workout_sets_update_own on public.workout_sets for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy recovery_metrics_select_own on public.recovery_metrics for select using (auth.uid() = user_id);
create policy recovery_metrics_insert_own on public.recovery_metrics for insert with check (auth.uid() = user_id);
create policy recovery_metrics_update_own on public.recovery_metrics for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy muscle_analytics_snapshots_select_own on public.muscle_analytics_snapshots for select using (auth.uid() = user_id);
create policy muscle_analytics_snapshots_insert_own on public.muscle_analytics_snapshots for insert with check (auth.uid() = user_id);
create policy muscle_analytics_snapshots_update_own on public.muscle_analytics_snapshots for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy coach_recommendations_select_own on public.coach_recommendations for select using (auth.uid() = user_id);
create policy coach_recommendations_insert_own on public.coach_recommendations for insert with check (auth.uid() = user_id);
create policy coach_recommendations_update_own on public.coach_recommendations for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy daily_training_decisions_select_own on public.daily_training_decisions for select using (auth.uid() = user_id);
create policy daily_training_decisions_insert_own on public.daily_training_decisions for insert with check (auth.uid() = user_id);
create policy daily_training_decisions_update_own on public.daily_training_decisions for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy cardio_prescriptions_select_own on public.cardio_prescriptions for select using (auth.uid() = user_id);
create policy cardio_prescriptions_insert_own on public.cardio_prescriptions for insert with check (auth.uid() = user_id);
create policy cardio_prescriptions_update_own on public.cardio_prescriptions for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy personalization_model_states_select_own on public.personalization_model_states for select using (auth.uid() = user_id);
create policy personalization_model_states_insert_own on public.personalization_model_states for insert with check (auth.uid() = user_id and cloud_sync_allowed = true);
create policy personalization_model_states_update_own on public.personalization_model_states for update using (auth.uid() = user_id) with check (auth.uid() = user_id and cloud_sync_allowed = true);

create policy sync_mutation_receipts_select_own on public.sync_mutation_receipts for select using (auth.uid() = user_id);
create policy sync_mutation_receipts_insert_own on public.sync_mutation_receipts for insert with check (auth.uid() = user_id);
create policy sync_mutation_receipts_update_own on public.sync_mutation_receipts for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
