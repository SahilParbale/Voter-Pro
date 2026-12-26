#!/usr/bin/env node
/**
 * Creates a dedicated Constituency (Tenant) and its TENANT_ADMIN user account
 * via Supabase Auth Admin API + `create_tenant_with_admin` RPC (idempotent by
 * slug and email).
 *
 * Usage:
 *   node scripts/provision_tenant_and_user.mjs \
 *     --email "krishnaniti2@gmail.com" \
 *     --password "..." \
 *     --name "Krishnaniti Mandrem" \
 *     --tenant-name "Mandrem Constituency" \
 *     --slug "mandrem-constituency" \
 *     --lang "en"
 */
import fs from 'node:fs';
import path from 'node:path';

function loadEnvFile(filePath) {
  if (!fs.existsSync(filePath)) return;
  const content = fs.readFileSync(filePath, 'utf8');
  for (const rawLine of content.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eqIdx = line.indexOf('=');
    if (eqIdx <= 0) continue;
    const key = line.slice(0, eqIdx).trim();
    let val = line.slice(eqIdx + 1).trim();
    if (
      (val.startsWith('"') && val.endsWith('"')) ||
      (val.startsWith("'") && val.endsWith("'"))
    ) {
      val = val.slice(1, -1);
    }
    if (!process.env[key]) {
      process.env[key] = val;
    }
  }
}

function parseArgs(argv) {
  const out = {};
  for (let i = 2; i < argv.length; i++) {
    const k = argv[i];
    if (!k.startsWith('--')) continue;
    const key = k.slice(2);
    const next = argv[i + 1];
    if (!next || next.startsWith('--')) {
      out[key] = 'true';
    } else {
      out[key] = next;
      i++;
    }
  }
  return out;
}

async function apiJson(url, serviceKey, options = {}) {
  const res = await fetch(url, {
    ...options,
    headers: {
      apikey: serviceKey,
      Authorization: `Bearer ${serviceKey}`,
      'Content-Type': 'application/json',
      ...(options.headers || {}),
    },
  });
  const text = await res.text();
  let json = null;
  try {
    json = text ? JSON.parse(text) : null;
  } catch {
    json = { raw: text };
  }
  return { ok: res.ok, status: res.status, data: json };
}

async function findExistingUserByEmail(supabaseUrl, serviceKey, email) {
  const target = email.trim().toLowerCase();
  let page = 1;
  while (true) {
    const res = await apiJson(
      `${supabaseUrl}/auth/v1/admin/users?page=${page}&per_page=200`,
      serviceKey,
      { method: 'GET' }
    );
    if (!res.ok) {
      throw new Error(res.data?.msg || res.data?.message || `listUsers failed (${res.status})`);
    }
    const users = res.data?.users ?? [];
    const match = users.find((u) => (u.email || '').toLowerCase() === target);
    if (match) return match;
    if (users.length < 200) return null;
    page += 1;
  }
}

async function main() {
  loadEnvFile(path.resolve(process.cwd(), '.env'));

  const args = parseArgs(process.argv);
  const email = (args.email || '').trim().toLowerCase();
  const password = args.password || '';
  const fullName = (args.name || 'Tenant Admin').trim();
  const tenantName = (args['tenant-name'] || 'New Constituency').trim();
  const slug = (args.slug || tenantName.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '')).trim();
  const mobile = (args.mobile || '').trim();
  const lang = (args.lang || 'en').trim();

  if (!email) {
    console.error('Missing --email argument.');
    process.exit(1);
  }

  const supabaseUrl = (process.env.VITE_SUPABASE_URL || '').replace(/\/+$/, '').trim();
  const serviceKey = (process.env.SUPABASE_SERVICE_ROLE_KEY || '').trim();
  if (!supabaseUrl || !serviceKey) {
    console.error('Missing VITE_SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY in .env');
    process.exit(1);
  }

  let userId = null;
  let createdNewAuthUser = false;

  try {
    const existingUser = await findExistingUserByEmail(supabaseUrl, serviceKey, email);
    if (existingUser) {
      userId = existingUser.id;
      if (password && password.length >= 8) {
        const upd = await apiJson(`${supabaseUrl}/auth/v1/admin/users/${userId}`, serviceKey, {
          method: 'PUT',
          body: JSON.stringify({
            password,
            email_confirm: true,
            user_metadata: { ...(existingUser.user_metadata || {}), full_name: fullName },
          }),
        });
        if (!upd.ok) {
          throw new Error(upd.data?.msg || upd.data?.message || `updateUser failed (${upd.status})`);
        }
      }
      console.log(`Using existing Auth user: ${userId}`);
    } else {
      if (!password || password.length < 8) {
        console.error('New user requires --password (min 8 chars).');
        process.exit(1);
      }
      const created = await apiJson(`${supabaseUrl}/auth/v1/admin/users`, serviceKey, {
        method: 'POST',
        body: JSON.stringify({
          email,
          password,
          email_confirm: true,
          user_metadata: { full_name: fullName, mobile_number: mobile },
        }),
      });
      if (!created.ok || !created.data?.id) {
        throw new Error(
          created.data?.msg || created.data?.message || `createUser failed (${created.status})`
        );
      }
      userId = created.data.id;
      createdNewAuthUser = true;
      console.log(`Created Auth user: ${userId}`);
    }

    // Check if tenant slug already exists
    const existingTenants = await apiJson(
      `${supabaseUrl}/rest/v1/tenants?slug=eq.${encodeURIComponent(slug)}&select=id,name,slug`,
      serviceKey,
      { method: 'GET' }
    );
    let tenantId = existingTenants.ok && Array.isArray(existingTenants.data) && existingTenants.data.length > 0
      ? existingTenants.data[0].id
      : null;

    if (!tenantId) {
      const rpcRes = await apiJson(
        `${supabaseUrl}/rest/v1/rpc/create_tenant_with_admin`,
        serviceKey,
        {
          method: 'POST',
          body: JSON.stringify({
            p_name: tenantName,
            p_slug: slug,
            p_admin_uid: userId,
            p_admin_name: fullName,
            p_admin_mobile: mobile || null,
            p_language: lang,
          }),
        }
      );
      if (!rpcRes.ok || !rpcRes.data?.tenant_id) {
        throw new Error(
          rpcRes.data?.message || rpcRes.data?.hint || `create_tenant_with_admin failed (${rpcRes.status})`
        );
      }
      tenantId = rpcRes.data.tenant_id;
      console.log(`Created Constituency "${tenantName}" (tenant_id=${tenantId})`);
    } else {
      console.log(`Found existing Constituency "${tenantName}" (tenant_id=${tenantId})`);
      const memRpc = await apiJson(
        `${supabaseUrl}/rest/v1/rpc/admin_manage_membership`,
        serviceKey,
        {
          method: 'POST',
          body: JSON.stringify({
            p_tenant_id: tenantId,
            p_target_uid: userId,
            p_role: 'TENANT_ADMIN',
            p_status: 'active',
            p_actor_user_id: userId,
          }),
        }
      );
      if (!memRpc.ok) {
        throw new Error(memRpc.data?.message || `admin_manage_membership failed (${memRpc.status})`);
      }
    }

    // Ensure profile email + last_active_tenant_id point cleanly to this tenant
    await apiJson(
      `${supabaseUrl}/rest/v1/rpc/admin_sync_user_profile`,
      serviceKey,
      {
        method: 'POST',
        body: JSON.stringify({
          p_user_id: userId,
          p_full_name: fullName,
          p_mobile: mobile || null,
          p_tenant_id: tenantId,
        }),
      }
    );
    await apiJson(
      `${supabaseUrl}/rest/v1/user_profiles?user_id=eq.${encodeURIComponent(userId)}`,
      serviceKey,
      {
        method: 'PATCH',
        headers: { Prefer: 'return=minimal' },
        body: JSON.stringify({
          email,
          last_active_tenant_id: tenantId,
        }),
      }
    );

    console.log(`TENANT_ID=${tenantId}`);
    console.log(`USER_ID=${userId}`);
  } catch (err) {
    console.error('Provisioning failed:', err?.message || err);
    if (createdNewAuthUser && userId) {
      console.warn(`Rolling back newly created Auth user ${userId}...`);
      await apiJson(`${supabaseUrl}/auth/v1/admin/users/${userId}`, serviceKey, {
        method: 'DELETE',
      });
    }
    process.exit(1);
  }
}

main();

