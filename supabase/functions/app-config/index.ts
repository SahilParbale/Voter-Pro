import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
};

serve((req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const minBuild = Number(Deno.env.get("MIN_SUPPORTED_BUILD") ?? "1");
  const maintenance = (Deno.env.get("MAINTENANCE_MODE") ?? "false").toLowerCase() === "true";
  const message = Deno.env.get("MAINTENANCE_MESSAGE") ?? "";

  return new Response(
    JSON.stringify({
      min_build: Number.isFinite(minBuild) ? minBuild : 1,
      maintenance,
      message,
    }),
    { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json", "Cache-Control": "no-store" } },
  );
});
