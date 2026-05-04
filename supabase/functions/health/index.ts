Deno.serve(() => {
  return new Response(JSON.stringify({ status: "ok", service: "pt3-supabase" }), {
    headers: { "content-type": "application/json" }
  });
});
