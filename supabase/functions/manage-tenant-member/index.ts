import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const ALLOWED_ROLES = ["TENANT_ADMIN", "MANAGER", "OPERATOR", "VIEWER"];
const ALLOWED_STATUS = ["active", "invited", "suspended"];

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

    const { tenant_id, email, full_name, mobile_number, role, status } = await req.json();
    if (!tenant_id || !email || !ALLOWED_ROLES.includes(role) || !ALLOWED_STATUS.includes(status ?? "active")) {
      return new Response(JSON.stringify({ error: "Invalid tenant_id, email, role, or status" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const { data: ctxRows, error: ctxErr } = await supabaseAdmin.rpc("admin_get_edge_auth_context", {
      p_tenant_id: tenant_id,
      p_actor_user_id: callerData.user.id,
    });
    if (ctxErr) throw ctxErr;
    const ctx = Array.isArray(ctxRows) ? ctxRows[0] : ctxRows;

    const canManage =
      ctx?.is_super_admin === true ||
      (ctx?.member_status === "active" && ctx?.member_role === "TENANT_ADMIN");

    if (!ctx || ctx.tenant_status !== "active" || !canManage) {
      return new Response(JSON.stringify({ error: "Forbidden: tenant inactive or TENANT_ADMIN required" }), {
        status: 403,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const targetEmail = String(email).trim().toLowerCase();
    let targetUser = null;
    let page = 1;
    while (!targetUser) {
      const { data: listData, error: listErr } = await supabaseAdmin.auth.admin.listUsers({ page, perPage: 200 });
      if (listErr) throw listErr;
      const users = listData?.users ?? [];
      targetUser = users.find((u) => (u.email || "").toLowerCase() === targetEmail) ?? null;
      if (targetUser || users.length < 200) break;
      page += 1;
    }

    if (targetUser) {
      newUserId = targetUser.id;
    } else {
      const { data: invited, error: invErr } = await supabaseAdmin.auth.admin.inviteUserByEmail(targetEmail, {
        data: { full_name: full_name ?? "", mobile_number: mobile_number ?? "" },
      });
      if (invErr || !invited?.user?.id) {
        throw invErr || new Error("Failed to invite member");
      }
      newUserId = invited.user.id;
      createdNewAuthUser = true;
    }

    const { error: profErr } = await supabaseAdmin.rpc("admin_sync_user_profile", {
      p_user_id: newUserId,
      p_full_name: full_name ?? "",
      p_mobile: mobile_number ?? null,
      p_tenant_id: tenant_id,
    });
    if (profErr) throw profErr;

    const { data: membershipId, error: memErr } = await supabaseAdmin.rpc("admin_manage_membership", {
      p_tenant_id: tenant_id,
      p_target_uid: newUserId,
      p_role: role,
      p_status: status ?? "active",
      p_actor_user_id: callerData.user.id,
    });
    if (memErr) throw memErr;

    return new Response(
      JSON.stringify({ success: true, user_id: newUserId, membership_id: membershipId }),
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
