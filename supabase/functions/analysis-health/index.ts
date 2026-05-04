import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

serve(() => {
  const hasUrl = Boolean(Deno.env.get("SUPABASE_URL"));
  const hasAnonKey = Boolean(Deno.env.get("SUPABASE_ANON_KEY"));

  return Response.json({
    status: hasUrl && hasAnonKey ? "ok" : "degraded",
    analysisRunId: null,
    rowsProcessed: 0,
    issuesFound: 0,
    durationMs: 0,
    warnings: hasUrl && hasAnonKey ? [] : ["Supabase Edge Function environment is incomplete."]
  });
});
