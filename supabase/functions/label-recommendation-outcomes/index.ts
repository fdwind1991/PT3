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
        run_type: "outcome_labeling",
        status: "running",
        triggered_by: "user_action",
        engine_version: "server-analysis-v1",
        science_rule_version: "pt3-science-v1",
        started_at: new Date().toISOString()
      })
      .select("id")
      .single();
    if (runError) throw runError;

    const { data: audits, error: auditError } = await supabase
      .from("recommendation_audits")
      .select("*")
      .order("created_at", { ascending: false })
      .limit(25);
    if (auditError) throw auditError;

    const { data: sessions, error: sessionError } = await supabase
      .from("workout_sessions")
      .select("*")
      .is("deleted_at", null)
      .order("started_at", { ascending: false })
      .limit(20);
    if (sessionError) throw sessionError;

    const { data: sets, error: setError } = await supabase
      .from("workout_sets")
      .select("*")
      .is("deleted_at", null)
      .order("completed_at", { ascending: false })
      .limit(100);
    if (setError) throw setError;

    let rowsProcessed = 0;
    for (const audit of audits ?? []) {
      rowsProcessed += 1;
      const accepted = sessions?.some((session) => session.created_at && audit.created_at && Date.parse(session.created_at) >= Date.parse(audit.created_at)) ?? false;
      const highPain = (sets ?? []).some((set) => (set.pain_score ?? 0) > 7);
      const improved = (sets ?? []).some((set) => set.is_pr === true || (set.estimated_one_rep_max ?? 0) > 0);
      const outcome = {
        user_id: userId,
        recommendation_audit_id: audit.id,
        recommendation_id: audit.recommendation_id,
        outcome_window: "next_session",
        performance_outcome: improved ? "improved" : sessions && sessions.length > 0 ? "maintained" : "insufficient_data",
        fatigue_outcome: sessions?.some((session) => (session.session_rpe ?? 0) >= 9) ? "high" : sessions && sessions.length > 0 ? "normal" : "insufficient_data",
        soreness_outcome: "unknown",
        pain_outcome: highPain ? "severe" : "none",
        adherence_outcome: accepted ? "completed" : "unknown",
        composite_reward_score: highPain ? -40 : improved ? 35 : 0,
        confidence: sessions && sessions.length > 0 ? 0.45 : 0.2,
        label_explanation: sessions && sessions.length > 0
          ? "Outcome label uses subsequent workout and set proxies; no black-box model is used."
          : "Insufficient subsequent session data for a strong outcome label."
      };
      const { error: outcomeError } = await supabase.from("recommendation_outcomes").insert(outcome);
      if (outcomeError) throw outcomeError;
    }

    await supabase
      .from("analysis_runs")
      .update({ status: "succeeded", confidence: rowsProcessed > 0 ? 0.4 : 0.2, finished_at: new Date().toISOString() })
      .eq("id", run.id);

    return json({
      status: "ok",
      analysisRunId: run.id,
      rowsProcessed,
      issuesFound: 0,
      durationMs: Date.now() - started,
      warnings: rowsProcessed > 0 ? [] : ["No recommendation audits available for outcome labeling."]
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
