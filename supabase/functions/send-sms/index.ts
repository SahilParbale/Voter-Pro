import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

function buildCorsHeaders(req: Request) {
  const allowedRaw = Deno.env.get("ALLOWED_ORIGINS") ?? "";
  const origin = req.headers.get("Origin") ?? "";
  const allowedList = allowedRaw.split(",").map((s) => s.trim()).filter(Boolean);
  const allowOrigin = allowedList.length === 0 || allowedList.includes(origin) ? (origin || "*") : "null";
  return {
    "Access-Control-Allow-Origin": allowOrigin,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
  };
}

serve(async (req) => {
  const corsHeaders = buildCorsHeaders(req);
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const authHeader = req.headers.get("Authorization") ?? "";
    const jwt = authHeader.replace(/^Bearer\s+/i, "").trim();
    if (!jwt) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { tenant_id, to, message } = await req.json();
    if (!tenant_id || !to || !message) {
      return new Response(JSON.stringify({ error: "Missing tenant_id, to, or message" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const supabaseAdmin = createClient(supabaseUrl, serviceKey, {
      auth: { autoRefreshToken: false, persistSession: false },
    });

    const { data: userData, error: userErr } = await supabaseAdmin.auth.getUser(jwt);
    if (userErr || !userData?.user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: ctxRows, error: ctxErr } = await supabaseAdmin.rpc("admin_get_edge_auth_context", {
      p_tenant_id: tenant_id,
      p_actor_user_id: userData.user.id,
    });
    if (ctxErr) throw ctxErr;

    const ctx = Array.isArray(ctxRows) ? ctxRows[0] : ctxRows;
    const allowedRole =
      ctx?.is_super_admin === true ||
      (ctx?.member_status === "active" && ["MANAGER", "TENANT_ADMIN"].includes(ctx?.member_role ?? ""));

    if (!ctx || ctx.tenant_status !== "active" || !allowedRole) {
      return new Response(JSON.stringify({ error: "Forbidden: tenant or role inactive" }), {
        status: 403,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const accountSid = Deno.env.get("TWILIO_ACCOUNT_SID");
    const authToken = Deno.env.get("TWILIO_AUTH_TOKEN");
    const fromNumber = Deno.env.get("TWILIO_PHONE_NUMBER");

    if (!accountSid || !authToken || !fromNumber) {
      return new Response(
        JSON.stringify({ success: true, mode: "mock", tenant_id }),
        { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const response = await fetch(
      `https://api.twilio.com/2010-04-01/Accounts/${accountSid}/Messages.json`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/x-www-form-urlencoded",
          Authorization: `Basic ${btoa(`${accountSid}:${authToken}`)}`,
        },
        body: new URLSearchParams({ To: to, From: fromNumber, Body: message }),
      },
    );

    const data = await response.json();
    if (!response.ok) {
      throw new Error(data.message || "Failed to send SMS");
    }

    return new Response(
      JSON.stringify({ success: true, mode: "twilio", tenant_id, sid: data.sid }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (error) {
    return new Response(
      JSON.stringify({ error: (error as Error).message }),
      { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }
});
