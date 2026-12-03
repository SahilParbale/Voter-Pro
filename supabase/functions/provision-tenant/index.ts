import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  let createdNewAuthUser = false;
  let newUserId: string | null = null;

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const supabaseAdmin = createClient(supabaseUrl, serviceKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });

  try {
    const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "").trim();
    if (!jwt) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: callerData, error: callerErr } = await supabaseAdmin.auth.getUser(jwt);
    if (callerErr || !callerData?.user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Verify SUPER_ADMIN via hardened RPC
    const defaultTid = "00000000-0000-4000-8000-000000000001";
    const { data: ctxRows, error: ctxErr } = await supabaseAdmin.rpc("admin_get_edge_auth_context", {
      p_tenant_id: defaultTid,
      p_actor_user_id: callerData.user.id,
    });
    if (ctxErr) throw ctxErr;
    const ctx = Array.isArray(ctxRows) ? ctxRows[0] : ctxRows;
    if (!ctx?.is_super_admin) {
      return new Response(JSON.stringify({ error: "Forbidden: SUPER_ADMIN required" }), {
        status: 403,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { tenant_name, tenant_slug, admin_email, admin_password, admin_name, admin_mobile, default_language } =
      await req.json();

    if (!tenant_name || !tenant_slug || !admin_email) {
      return new Response(JSON.stringify({ error: "Missing tenant_name, tenant_slug, or admin_email" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Look up existing user first so compensation never deletes a pre-existing user
    const targetEmail = String(admin_email).trim().toLowerCase();
    let existingUser = null;
    let page = 1;
    while (!existingUser) {
      const { data: listData, error: listErr } = await supabaseAdmin.auth.admin.listUsers({ page, perPage: 200 });
      if (listErr) throw listErr;
      const users = listData?.users ?? [];
      existingUser = users.find((u) => (u.email || "").toLowerCase() === targetEmail) ?? null;
      if (existingUser || users.length < 200) break;
      page += 1;
    }

    if (existingUser) {
      newUserId = existingUser.id;
    } else {
      const { data: created, error: createErr } = admin_password
        ? await supabaseAdmin.auth.admin.createUser({
            email: targetEmail,
            password: String(admin_password),
            email_confirm: true,
            user_metadata: { full_name: admin_name ?? "", mobile_number: admin_mobile ?? "" },
          })
        : await supabaseAdmin.auth.admin.inviteUserByEmail(targetEmail, {
            data: { full_name: admin_name ?? "", mobile_number: admin_mobile ?? "" },
          });
      if (createErr || !created?.user?.id) {
        throw createErr || new Error("Failed to provision admin user");
      }
      newUserId = created.user.id;
      createdNewAuthUser = true;
    }

    const { data: tenantResult, error: provErr } = await supabaseAdmin.rpc("create_tenant_with_admin", {
      p_name: tenant_name,
      p_slug: tenant_slug,
      p_admin_uid: newUserId,
      p_admin_name: admin_name ?? "",
      p_admin_mobile: admin_mobile ?? "",
      p_language: default_language ?? "mr",
    });
    if (provErr) throw provErr;

    return new Response(
      JSON.stringify({ success: true, tenant: tenantResult, admin_user_id: newUserId }),
      { status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (error) {
    if (createdNewAuthUser && newUserId) {
      await supabaseAdmin.auth.admin.deleteUser(newUserId);
    }
    return new Response(
      JSON.stringify({ error: (error as Error).message }),
      { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }
});
