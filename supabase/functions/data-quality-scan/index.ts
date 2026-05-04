import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "@supabase/supabase-js";

type Issue = {
  user_id: string;
  analysis_run_id?: string;
  entity_type: string;
  entity_id?: string;
  entity_client_id?: string;
  issue_type: string;
  severity: "info" | "warning" | "blocking";
  field_name?: string;
  detected_value?: string;
  expected_range?: string;
  message: string;
  suggested_action?: string;
};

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

function addIssue(issues: Issue[], issue: Issue) {
  issues.push(issue);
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
        run_type: "data_quality",
        status: "running",
        triggered_by: "user_action",
        engine_version: "server-analysis-v1",
        science_rule_version: "pt3-science-v1",
        started_at: new Date().toISOString()
      })
      .select("id")
      .single();
    if (runError) throw runError;

    const issues: Issue[] = [];
    const [sessionsResult, exercisesResult, setsResult, bodyResult, recoveryResult] = await Promise.all([
      supabase.from("workout_sessions").select("*").is("deleted_at", null),
      supabase.from("workout_exercises").select("*").is("deleted_at", null),
      supabase.from("workout_sets").select("*").is("deleted_at", null),
      supabase.from("body_metric_snapshots").select("*").is("deleted_at", null).order("measured_at", { ascending: true }),
      supabase.from("recovery_metrics").select("*").is("deleted_at", null)
    ]);

    if (sessionsResult.error) throw sessionsResult.error;
    if (exercisesResult.error) throw exercisesResult.error;
    if (setsResult.error) throw setsResult.error;
    if (bodyResult.error) throw bodyResult.error;
    if (recoveryResult.error) throw recoveryResult.error;

    const sessions = sessionsResult.data ?? [];
    const exercises = exercisesResult.data ?? [];
    const sets = setsResult.data ?? [];
    const bodyMetrics = bodyResult.data ?? [];
    const recoveryMetrics = recoveryResult.data ?? [];
    const exerciseSessionKeys = new Set(exercises.map((row) => row.session_client_id));
    const sessionKeys = new Set(sessions.map((row) => row.client_generated_id));
    const exerciseKeys = new Set(exercises.map((row) => row.client_generated_id));
    const sessionExerciseCounts = new Map<string, number>();
    for (const exercise of exercises) {
      sessionExerciseCounts.set(exercise.session_client_id, (sessionExerciseCounts.get(exercise.session_client_id) ?? 0) + 1);
    }

    for (const session of sessions) {
      const common = { user_id: userId, analysis_run_id: run.id, entity_type: "workout_session", entity_id: session.id, entity_client_id: session.client_generated_id };
      if (!session.started_at) addIssue(issues, { ...common, issue_type: "missing_started_at", severity: "blocking", field_name: "started_at", message: "Workout session is missing started_at." });
      if (session.started_at && session.ended_at && Date.parse(session.ended_at) < Date.parse(session.started_at)) {
        addIssue(issues, { ...common, issue_type: "session_ended_before_started", severity: "blocking", field_name: "ended_at", message: "Workout session ended before it started." });
      }
      if (session.started_at && session.ended_at && Date.parse(session.ended_at) - Date.parse(session.started_at) > 5 * 60 * 60 * 1000) {
        addIssue(issues, { ...common, issue_type: "session_duration_extreme", severity: "warning", field_name: "ended_at", message: "Workout session duration is over five hours." });
      }
      if ((sessionExerciseCounts.get(session.client_generated_id) ?? 0) === 0 && !exerciseSessionKeys.has(session.client_generated_id)) {
        addIssue(issues, { ...common, issue_type: "session_without_exercises", severity: "warning", message: "Workout session has no synced exercises." });
      }
    }

    for (const exercise of exercises) {
      const common = { user_id: userId, analysis_run_id: run.id, entity_type: "workout_exercise", entity_id: exercise.id, entity_client_id: exercise.client_generated_id };
      if (!exercise.exercise_id) addIssue(issues, { ...common, issue_type: "missing_exercise_id", severity: "blocking", field_name: "exercise_id", message: "Workout exercise is missing exercise_id." });
      if ((exercise.exercise_order ?? 0) < 0) addIssue(issues, { ...common, issue_type: "negative_exercise_order", severity: "warning", field_name: "exercise_order", message: "Workout exercise order is negative." });
      if (!sessionKeys.has(exercise.session_client_id)) addIssue(issues, { ...common, issue_type: "missing_session_reference", severity: "blocking", field_name: "session_client_id", message: "Workout exercise references a missing session." });
    }

    const setNumbers = new Set<string>();
    for (const set of sets) {
      const common = { user_id: userId, analysis_run_id: run.id, entity_type: "workout_set", entity_id: set.id, entity_client_id: set.client_generated_id };
      if ((set.reps ?? 0) < 0) addIssue(issues, { ...common, issue_type: "negative_reps", severity: "blocking", field_name: "reps", detected_value: String(set.reps), expected_range: "0...100", message: "Workout set has negative reps." });
      if ((set.reps ?? 0) > 100) addIssue(issues, { ...common, issue_type: "reps_extreme", severity: "warning", field_name: "reps", detected_value: String(set.reps), expected_range: "0...100", message: "Workout set reps are unusually high." });
      if ((set.load_kg ?? 0) < 0) addIssue(issues, { ...common, issue_type: "negative_load", severity: "blocking", field_name: "load_kg", detected_value: String(set.load_kg), expected_range: ">= 0", message: "Workout set has negative load." });
      if ((set.load_kg ?? 0) > 1000) addIssue(issues, { ...common, issue_type: "load_extreme", severity: "warning", field_name: "load_kg", detected_value: String(set.load_kg), expected_range: "0...1000", message: "Workout set load is unusually high." });
      if (set.rir !== null && set.rir !== undefined && (set.rir < 0 || set.rir > 10)) addIssue(issues, { ...common, issue_type: "rir_out_of_range", severity: "warning", field_name: "rir", message: "RIR is outside 0...10." });
      if (set.rpe !== null && set.rpe !== undefined && (set.rpe < 0 || set.rpe > 10)) addIssue(issues, { ...common, issue_type: "rpe_out_of_range", severity: "warning", field_name: "rpe", message: "RPE is outside 0...10." });
      if ((set.pain_score ?? 0) > 7) addIssue(issues, { ...common, issue_type: "high_pain", severity: "warning", field_name: "pain_score", message: "Pain score is high and should be reviewed." });
      if (!exerciseKeys.has(set.workout_exercise_client_id)) addIssue(issues, { ...common, issue_type: "missing_exercise_reference", severity: "blocking", field_name: "workout_exercise_client_id", message: "Workout set references a missing exercise." });
      const duplicateKey = `${set.workout_exercise_client_id}:${set.set_number}`;
      if (setNumbers.has(duplicateKey)) addIssue(issues, { ...common, issue_type: "duplicate_set_number", severity: "warning", field_name: "set_number", message: "Duplicate set number for the same exercise." });
      setNumbers.add(duplicateKey);
    }

    let previousBodyMass: number | null = null;
    let previousMeasuredAt = 0;
    for (const metric of bodyMetrics) {
      const common = { user_id: userId, analysis_run_id: run.id, entity_type: "body_metric_snapshot", entity_id: metric.id, entity_client_id: metric.client_generated_id };
      if (metric.body_mass_kg !== null && metric.body_mass_kg !== undefined && (metric.body_mass_kg < 30 || metric.body_mass_kg > 250)) {
        addIssue(issues, { ...common, issue_type: "body_mass_out_of_range", severity: "warning", field_name: "body_mass_kg", message: "Body mass is outside expected human review range." });
      }
      if (metric.height_cm !== null && metric.height_cm !== undefined && (metric.height_cm < 120 || metric.height_cm > 230)) {
        addIssue(issues, { ...common, issue_type: "height_out_of_range", severity: "warning", field_name: "height_cm", message: "Height is outside expected human review range." });
      }
      const measuredAt = Date.parse(metric.measured_at ?? "");
      if (previousBodyMass !== null && metric.body_mass_kg !== null && metric.body_mass_kg !== undefined && Math.abs(metric.body_mass_kg - previousBodyMass) > 5 && measuredAt - previousMeasuredAt <= 24 * 60 * 60 * 1000) {
        addIssue(issues, { ...common, issue_type: "body_mass_jump", severity: "warning", field_name: "body_mass_kg", message: "Body mass changed by more than 5 kg within 24 hours." });
      }
      previousBodyMass = metric.body_mass_kg ?? previousBodyMass;
      previousMeasuredAt = Number.isFinite(measuredAt) ? measuredAt : previousMeasuredAt;
    }

    for (const metric of recoveryMetrics) {
      const common = { user_id: userId, analysis_run_id: run.id, entity_type: "recovery_metric", entity_id: metric.id, entity_client_id: metric.client_generated_id };
      if (metric.healthkit_derived === true && metric.cloud_sync_allowed !== true) addIssue(issues, { ...common, issue_type: "healthkit_without_cloud_consent", severity: "blocking", field_name: "cloud_sync_allowed", message: "HealthKit-derived recovery metric is not allowed for cloud analysis." });
      if (metric.hrv_sdnn !== null && metric.hrv_sdnn !== undefined && (metric.hrv_sdnn < 5 || metric.hrv_sdnn > 250)) addIssue(issues, { ...common, issue_type: "hrv_unrealistic", severity: "warning", field_name: "hrv_sdnn", message: "HRV value is outside review range." });
      if (metric.resting_heart_rate !== null && metric.resting_heart_rate !== undefined && (metric.resting_heart_rate < 35 || metric.resting_heart_rate > 120)) addIssue(issues, { ...common, issue_type: "rhr_unrealistic", severity: "warning", field_name: "resting_heart_rate", message: "Resting heart rate is outside review range." });
      if ((metric.sleep_duration_minutes ?? 0) > 900) addIssue(issues, { ...common, issue_type: "sleep_duration_extreme", severity: "warning", field_name: "sleep_duration_minutes", message: "Sleep duration is over 15 hours." });
    }

    const blocking = issues.filter((issue) => issue.severity === "blocking").length;
    const warning = issues.filter((issue) => issue.severity === "warning").length;
    const info = issues.filter((issue) => issue.severity === "info").length;
    const reportStatus = blocking > 0 ? "blocking_issues" : warning > 0 ? "warnings" : "clean";
    const score = Math.max(0, 100 - blocking * 25 - warning * 8 - info * 2);

    const { data: report, error: reportError } = await supabase
      .from("data_quality_reports")
      .insert({
        user_id: userId,
        analysis_run_id: run.id,
        total_issues: issues.length,
        blocking_issues: blocking,
        warning_issues: warning,
        info_issues: info,
        score,
        status: reportStatus,
        summary: issues.length === 0 ? "No data quality issues detected." : `${issues.length} data quality issue(s) detected.`
      })
      .select("id")
      .single();
    if (reportError) throw reportError;
    if (issues.length > 0) {
      const issueRows = issues.map((issue) => ({ ...issue, report_id: report.id }));
      const { error: issueError } = await supabase.from("data_quality_issues").insert(issueRows);
      if (issueError) throw issueError;
    }

    await supabase
      .from("analysis_runs")
      .update({ status: "succeeded", confidence: issues.length === 0 ? 0.8 : 0.6, finished_at: new Date().toISOString() })
      .eq("id", run.id);

    return json({
      status: "ok",
      analysisRunId: run.id,
      rowsProcessed: sessions.length + exercises.length + sets.length + bodyMetrics.length + recoveryMetrics.length,
      issuesFound: issues.length,
      durationMs: Date.now() - started,
      warnings: []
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
