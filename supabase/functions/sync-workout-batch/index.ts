import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

type WorkoutBatchRPCResult = {
  status?: "succeeded" | "duplicate" | "failed";
  batchId?: string;
  remoteMappings?: unknown[];
  invalidationsCreated?: number;
  warnings?: unknown[];
  errors?: Array<{ scope?: string; code?: string; message?: string; retryable?: boolean }>;
};

serve(async (request) => {
  if (request.method !== "POST") {
    return json({ error: "method_not_allowed" }, 405);
  }

  const authorization = request.headers.get("authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return json({ error: "missing_authenticated_user_token" }, 401);
  }

  const token = authorization.slice("Bearer ".length);
  const payload = await request.json().catch(() => null);
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
    return json({ error: "invalid_json_payload" }, 400);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
  if (!supabaseUrl || !anonKey) {
    return json({ error: "supabase_function_env_missing" }, 500);
  }

  const supabase = createClient(supabaseUrl, anonKey, {
    global: {
      headers: {
        Authorization: authorization
      }
    },
    auth: {
      persistSession: false,
      autoRefreshToken: false
    }
  });

  const { data: userData, error: userError } = await supabase.auth.getUser(token);
  if (userError || !userData.user) {
    return json({ error: "invalid_authenticated_user_token" }, 401);
  }

  const startedAt = performance.now();
  const { data, error } = await supabase.rpc("pt3_sync_workout_batch", { payload });
  const durationMs = Math.round(performance.now() - startedAt);

  if (error) {
    return json({
      status: "failed",
      error: "rpc_failed",
      durationMs
    }, 500);
  }

  const result = (data ?? {}) as WorkoutBatchRPCResult;
  if (result.status === "failed") {
    return json({
      ...result,
      durationMs
    }, 400);
  }

  return json({
    ...result,
    durationMs
  }, 200);
});

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" }
  });
}
