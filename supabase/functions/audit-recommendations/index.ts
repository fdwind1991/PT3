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

function text(row: Record<string, unknown>) {
  return `${row.title ?? ""} ${row.explanation ?? ""} ${row.action ?? ""}`.toLowerCase();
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
        run_type: "recommendation_audit",
        status: "running",
        triggered_by: "user_action",
        engine_version: "server-analysis-v1",
        science_rule_version: "pt3-science-v1",
        started_at: new Date().toISOString()
      })
      .select("id")
      .single();
    if (runError) throw runError;

    const { data: recommendations, error: recommendationError } = await supabase
      .from("coach_recommendations")
      .select("*")
      .is("deleted_at", null)
      .order("created_at", { ascending: false })
      .limit(50);
    if (recommendationError) throw recommendationError;

    let rowsProcessed = 0;
    let issues = 0;
    for (const recommendation of recommendations ?? []) {
      rowsProcessed += 1;
      const combined = text(recommendation);
      const guardrails: { guardrail_key: string; guardrail_status: "passed" | "warning" | "blocked"; message: string }[] = [];
      if (!recommendation.title) guardrails.push({ guardrail_key: "title_present", guardrail_status: "warning", message: "Recommendation title is missing." });
      if (!recommendation.explanation) guardrails.push({ guardrail_key: "explanation_present", guardrail_status: "warning", message: "Recommendation explanation is missing." });
      if (!recommendation.action) guardrails.push({ guardrail_key: "action_present", guardrail_status: "warning", message: "Recommendation action is missing." });
      if (recommendation.confidence === null || recommendation.confidence === undefined) guardrails.push({ guardrail_key: "confidence_present", guardrail_status: "warning", message: "Recommendation confidence is missing." });
      if (!recommendation.evidence_grade) guardrails.push({ guardrail_key: "evidence_grade_present", guardrail_status: "warning", message: "Evidence grade is missing." });
      const hrvOnlyDeload = combined.includes("hrv") && combined.includes("deload") && !/(sleep|slaap|rhr|rusthartslag|performance|prestatie|soreness|readiness|herstel)/.test(combined);
      if (hrvOnlyDeload) guardrails.push({ guardrail_key: "no_hrv_only_deload", guardrail_status: "blocked", message: "Deload cannot be based on HRV alone." });
      if (/(deadlift|rdl|hinge|squat)/.test(combined) && /(rir 0|failure|falen)/.test(combined)) guardrails.push({ guardrail_key: "no_failure_on_high_risk_hinge", guardrail_status: "blocked", message: "High-risk hinge/squat failure recommendation needs blocking review." });
      if (combined.includes("recovery limited") && /(add volume|extra volume|volume verhogen|\+ sets)/.test(combined)) guardrails.push({ guardrail_key: "no_volume_increase_when_recovery_limited", guardrail_status: "blocked", message: "Volume increase conflicts with recovery-limited signal." });
      if (combined.includes("hiit") && /(legs|quads|lower-body|benen|vermoeid)/.test(combined)) guardrails.push({ guardrail_key: "no_hiit_near_heavy_legs_when_fatigued", guardrail_status: "blocked", message: "HIIT near fatigued heavy legs should be blocked." });
      if ((recommendation.confidence ?? 0) > 0.8 && combined.includes("insufficient data")) guardrails.push({ guardrail_key: "no_high_confidence_without_minimum_data", guardrail_status: "blocked", message: "High confidence conflicts with insufficient data." });

      const stale = recommendation.created_at && Date.now() - Date.parse(recommendation.created_at) > 14 * 24 * 60 * 60 * 1000 && recommendation.accepted !== true;
      const blocked = guardrails.some((guardrail) => guardrail.guardrail_status === "blocked");
      const warnings = guardrails.some((guardrail) => guardrail.guardrail_status === "warning");
      const auditStatus = stale ? "stale" : blocked ? "guardrail_violation" : warnings ? "warning" : "valid";
      if (auditStatus !== "valid") issues += 1;

      const { data: audit, error: auditError } = await supabase
        .from("recommendation_audits")
        .insert({
          user_id: userId,
          recommendation_id: recommendation.id,
          recommendation_client_id: recommendation.client_generated_id,
          analysis_run_id: run.id,
          recommendation_type: recommendation.recommendation_type,
          title: recommendation.title,
          action: recommendation.action,
          confidence: recommendation.confidence,
          evidence_grade: recommendation.evidence_grade,
          engine_version: "server-analysis-v1",
          science_rule_version: "pt3-science-v1",
          input_data_hash: `recommendation:${recommendation.client_generated_id}`,
          output_hash: `audit:${auditStatus}:${guardrails.length}`,
          audit_status: auditStatus
        })
        .select("id")
        .single();
      if (auditError) throw auditError;

      if (guardrails.length === 0) {
        guardrails.push({ guardrail_key: "recommendation_audit_baseline", guardrail_status: "passed", message: "Baseline recommendation audit checks passed." });
      }
      const guardrailRows = guardrails.map((guardrail) => ({
        user_id: userId,
        recommendation_audit_id: audit.id,
        guardrail_key: guardrail.guardrail_key,
        guardrail_status: guardrail.guardrail_status,
        message: guardrail.message
      }));
      const { error: guardrailError } = await supabase.from("recommendation_guardrails").insert(guardrailRows);
      if (guardrailError) throw guardrailError;

      const { error: signalError } = await supabase.from("recommendation_signals").insert({
        user_id: userId,
        recommendation_audit_id: audit.id,
        signal_type: "audit",
        signal_key: auditStatus,
        signal_value: String(guardrails.length),
        weight: blocked ? 1 : warnings ? 0.5 : 0,
        confidence: recommendation.confidence ?? 0.3,
        explanation: "Server-side audit checks validate explainability and guardrails without generating new recommendations."
      });
      if (signalError) throw signalError;
    }

    await supabase
      .from("analysis_runs")
      .update({ status: "succeeded", confidence: rowsProcessed > 0 ? 0.7 : 0.2, finished_at: new Date().toISOString() })
      .eq("id", run.id);

    return json({
      status: "ok",
      analysisRunId: run.id,
      rowsProcessed,
      issuesFound: issues,
      durationMs: Date.now() - started,
      warnings: rowsProcessed > 0 ? [] : ["No recommendations available to audit."]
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
