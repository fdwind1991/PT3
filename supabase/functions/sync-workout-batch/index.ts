type SyncWorkoutBatchRequest = {
  userId?: string;
  session?: unknown;
  exercises?: unknown[];
  sets?: unknown[];
  mutationReceipts?: unknown[];
};

Deno.serve(async (request) => {
  const authorization = request.headers.get("authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return json({ error: "missing authenticated user token" }, 401);
  }

  const payload = (await request.json().catch(() => null)) as SyncWorkoutBatchRequest | null;
  if (!payload) {
    return json({ error: "invalid json payload" }, 400);
  }

  // MVP app sync uses authenticated client upserts through RLS.
  // This function is intentionally a scaffold for future transactional batch sync.
  // It must validate JWT/user ownership before applying writes.
  return json({
    error: "sync-workout-batch edge function is scaffolded; use client RLS upsert path for MVP"
  }, 501);
});

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json" }
  });
}
