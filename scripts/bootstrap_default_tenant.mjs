#!/usr/bin/env node
/**
 * M4: Server-Side Auth Admin Bootstrap Script (NEVER touches auth.users via SQL)
 * Zero external npm dependencies (uses Node.js built-in fetch + .env parser).
 * Provisions initial TENANT_ADMIN / users via Supabase Auth Admin API.
 * Never deletes pre-existing Auth users during rollback compensation.
 *
 * Usage:
 *   node scripts/bootstrap_default_tenant.mjs --email admin@example.com --password "..." --name "Admin User" --mobile "9876543210"
 */
import fs from 'node:fs';
import path from 'node:path';

const DEFAULT_TENANT_ID = '00000000-0000-4000-8000-000000000001';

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
  const email = (args.email || '').trim();
  const password = args.password || '';
  const fullName = (args.name || 'Default Admin').trim();
  const mobile = (args.mobile || '').trim();
  const tenantId = (args['tenant-id'] || DEFAULT_TENANT_ID).trim();
  const role = (args.role || 'TENANT_ADMIN').trim();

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

  let createdNewAuthUser = false;
  let userId = null;

  try {
    const existing = await findExistingUserByEmail(supabaseUrl, serviceKey, email);
    if (existing) {
      userId = existing.id;
      console.log(`Found existing Auth user: ${userId}`);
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
      console.log(`Created new Auth user: ${userId}`);
    }

    // Sync profile via M5 RPC if available, else direct pre-M5 table upsert
    const profileRpc = await apiJson(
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
    if (!profileRpc.ok) {
      const upRes = await apiJson(
        `${supabaseUrl}/rest/v1/user_profiles?on_conflict=user_id`,
        serviceKey,
        {
          method: 'POST',
          headers: { Prefer: 'resolution=merge-duplicates,return=minimal' },
          body: JSON.stringify({
            user_id: userId,
            full_name: fullName,
            mobile_number: mobile || null,
            email,
            last_active_tenant_id: tenantId,
          }),
        }
      );
      if (!upRes.ok) {
        throw new Error(upRes.data?.message || `user_profiles upsert failed (${upRes.status})`);
      }
    }

    // Grant membership via M5 RPC if available, else direct pre-M5 table upsert
    const memRpc = await apiJson(
      `${supabaseUrl}/rest/v1/rpc/admin_manage_membership`,
      serviceKey,
      {
        method: 'POST',
        body: JSON.stringify({
          p_tenant_id: tenantId,
          p_target_uid: userId,
          p_role: role,
          p_status: 'active',
          p_actor_user_id: userId,
        }),
      }
    );
    if (!memRpc.ok) {
      const memRes = await apiJson(
        `${supabaseUrl}/rest/v1/tenant_memberships?on_conflict=tenant_id,user_id`,
        serviceKey,
        {
          method: 'POST',
          headers: { Prefer: 'resolution=merge-duplicates,return=minimal' },
          body: JSON.stringify({
            tenant_id: tenantId,
            user_id: userId,
            role,
            status: 'active',
            invited_by: userId,
          }),
        }
      );
      if (!memRes.ok) {
        throw new Error(
          memRes.data?.message || `tenant_memberships upsert failed (${memRes.status})`
        );
      }
    }

    console.log('\nBootstrap complete!');
    console.log(`  user_id  : ${userId}`);
    console.log(`  tenant_id: ${tenantId}`);
    console.log(`  role     : ${role}`);
    console.log('\nIf this user should also be a platform SUPER_ADMIN, run this once in Supabase SQL Editor:');
    console.log(
      `  INSERT INTO public.platform_admins (user_id, notes) VALUES ('${userId}', 'Initial Super Admin') ON CONFLICT (user_id) DO NOTHING;`
    );
  } catch (err) {
    console.error('Bootstrap failed:', err?.message || err);
    if (createdNewAuthUser && userId) {
      console.warn(`Rolling back newly created Auth user ${userId}...`);
      await apiJson(`${supabaseUrl}/auth/v1/admin/users/${userId}`, serviceKey, {
        method: 'DELETE',
      });
    } else {
      console.warn('Pre-existing Auth user was NOT deleted.');
    }
    process.exit(1);
  }
}

main();
