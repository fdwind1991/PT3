import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "@supabase/supabase-js";

const json = (body: Record<string, unknown>, status = 200) =>
  Response.json(body, { status });

function clientForRequest(req: Request) {
  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const authorization = req.headers.get("Authorization") ?? "";
  if (!url || !anonKey) throw new Error("Edge Function Supabase environment missing.");
  if (!authorization.startsWith("Bearer ")) throw new Error("Authorization bearer token required.");
  return createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } }
  });
}

serve(async (req) => {
  const started = Date.now();
  try {
    const supabase = clientForRequest(req);
    const { data: authData, error: authError } = await supabase.auth.getUser();
    if (authError || !authData.user) return json({ status: "unauthorized", warnings: ["Authentication failed."] }, 401);
    const userId = authData.user.id;

    const { data: run, error: runError } = await supabase
      .from("analysis_runs")
      .insert({
        user_id: userId,
        run_type: "muscle_analytics",
        status: "running",
        triggered_by: "user_action",
        engine_version: "server-analysis-v1",
        science_rule_version: "pt3-science-v1",
        exercise_seed_version: "pt3-seed-v1",
        started_at: new Date().toISOString()
      })
      .select("id")
      .single();
    if (runError) throw runError;

    const [sessionsResult, exercisesResult, setsResult] = await Promise.all([
      supabase.from("workout_sessions").select("*").is("deleted_at", null).order("started_at", { ascending: true }),
      supabase.from("workout_exercises").select("*").is("deleted_at", null),
      supabase.from("workout_sets").select("*").is("deleted_at", null)
    ]);
    if (sessionsResult.error) throw sessionsResult.error;
    if (exercisesResult.error) throw exercisesResult.error;
    if (setsResult.error) throw setsResult.error;

    const sessions = sessionsResult.data ?? [];
    const exercises = exercisesResult.data ?? [];
    const sets = setsResult.data ?? [];
    const exerciseByClientId = new Map(exercises.map((exercise) => [exercise.client_generated_id, exercise]));
    const sessionByClientId = new Map(sessions.map((session) => [session.client_generated_id, session]));
    const summary = new Map<string, {
      sets: number;
      volume: number;
      rirTotal: number;
      rirCount: number;
      failure: number;
      jointStress: number;
      jointCount: number;
    }>();

    let startDate = sessions[0]?.started_at ? String(sessions[0].started_at).slice(0, 10) : new Date().toISOString().slice(0, 10);
    let endDate = sessions[sessions.length - 1]?.ended_at ?? sessions[sessions.length - 1]?.started_at;
    endDate = endDate ? String(endDate).slice(0, 10) : startDate;

    for (const set of sets) {
      const exercise = exerciseByClientId.get(set.workout_exercise_client_id);
      if (!exercise) continue;
      const session = sessionByClientId.get(exercise.session_client_id);
      if (!session) continue;
      const key = exercise.exercise_id ?? "unknown_exercise";
      const current = summary.get(key) ?? { sets: 0, volume: 0, rirTotal: 0, rirCount: 0, failure: 0, jointStress: 0, jointCount: 0 };
      current.sets += 1;
      current.volume += Number(set.volume_load ?? ((set.load_kg ?? 0) * (set.reps ?? 0)));
      if (set.rir !== null && set.rir !== undefined) {
        current.rirTotal += Number(set.rir);
        current.rirCount += 1;
        if (Number(set.rir) <= 0) current.failure += 1;
      }
      if (set.perceived_joint_stress !== null && set.perceived_joint_stress !== undefined) {
        current.jointStress += Number(set.perceived_joint_stress);
        current.jointCount += 1;
      }
      summary.set(key, current);
    }

    const rows = Array.from(summary.entries()).map(([exerciseId, value]) => ({
      user_id: userId,
      analysis_run_id: run.id,
      date_range_start: startDate,
      date_range_end: endDate,
      muscle_id: exerciseId,
      direct_sets: value.sets,
      indirect_sets: 0,
      fractional_sets: value.sets,
      effective_sets: value.sets,
      lengthened_effective_sets: null,
      shortened_effective_sets: null,
      volume_load: value.volume,
      average_rir: value.rirCount > 0 ? value.rirTotal / value.rirCount : null,
      failure_exposure: value.failure,
      local_fatigue_score: Math.min(100, value.sets * 8 + value.failure * 10),
      systemic_fatigue_score: Math.min(100, value.sets * 4 + value.failure * 10),
      recovery_debt: null,
      joint_stress_score: value.jointCount > 0 ? value.jointStress / value.jointCount : null,
      status: value.sets === 0 ? "unknown" : value.sets > 20 ? "high" : "productive",
      confidence: 0.45,
      engine_version: "server-analysis-v1",
      science_rule_version: "pt3-science-v1",
      input_data_hash: `sessions:${sessions.length}:sets:${sets.length}`,
      output_hash: `summary:${exerciseId}:${value.sets}:${value.volume}`
    }));

    if (rows.length > 0) {
      const { error: upsertError } = await supabase
        .from("server_muscle_analytics_snapshots")
        .upsert(rows, { onConflict: "user_id,date_range_start,date_range_end,muscle_id,engine_version" });
      if (upsertError) throw upsertError;
    }

    const { error: featureError } = await supabase
      .from("feature_snapshots")
      .upsert({
        user_id: userId,
        analysis_run_id: run.id,
        snapshot_date: endDate,
        feature_scope: "user",
        scope_id: "weekly_training_summary",
        feature_schema_version: "pt3-feature-schema-v1",
        features_json: {
          workoutSessions: sessions.length,
          workoutExercises: exercises.length,
          workoutSets: sets.length,
          summaryRows: rows.length,
          engine: "server-analysis-v1"
        },
        source: "server_analysis",
        contains_healthkit_derived_data: false,
        contains_personalization_data: false,
        cloud_sync_allowed: false,
        confidence: rows.length > 0 ? 0.45 : 0.2
      }, { onConflict: "user_id,snapshot_date,feature_scope,scope_id,feature_schema_version" });
    if (featureError) throw featureError;

    await supabase
      .from("analytics_invalidation_queue")
      .update({ status: "succeeded", updated_at: new Date().toISOString() })
      .eq("status", "pending")
      .in("invalidation_type", ["workout_changed", "set_changed"]);

    await supabase
      .from("analysis_runs")
      .update({ status: "succeeded", confidence: rows.length > 0 ? 0.45 : 0.2, finished_at: new Date().toISOString() })
      .eq("id", run.id);

    return json({
      status: "ok",
      analysisRunId: run.id,
      rowsProcessed: sets.length,
      issuesFound: 0,
      durationMs: Date.now() - started,
      warnings: rows.length > 0 ? ["MVP recompute uses exercise-level summaries until full science parity is implemented."] : ["Insufficient workout data for server analytics snapshot."]
    });
  } catch (error) {
    return json({
      status: "error",
      analysisRunId: null,
      rowsProcessed: 0,
      issuesFound: 0,
      durationMs: Date.now() - started,
      warnings: [error instanceof Error ? error.message : "Unknown error"]
    }, 500);
  }
});
