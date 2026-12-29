// Supabase Edge Function: manage-user
// Lets an ADMIN create / reset / delete the login of a member or another admin.
// Deploy:  supabase functions deploy manage-user
// (The service-role key never reaches the browser - it only lives inside this function.)
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const LOGIN_DOMAIN = 'ytccms.app';               // must match LOGIN_DOMAIN in supabase-adapter.js
const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type' };
const json = (b: unknown, status = 200) => new Response(JSON.stringify(b), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  try {
    const url = Deno.env.get('SUPABASE_URL')!;
    const caller = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, { global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } } });
    const { data: { user } } = await caller.auth.getUser();
    if (!user) throw new Error('Not signed in');

    const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
    const { data: me } = await admin.from('admins').select('id,is_permanent').eq('auth_user_id', user.id).eq('is_active', true).maybeSingle();
    if (!me) throw new Error('Only administrators can do this');

    const body = await req.json();
    const { action, role, id } = body;
    let password: string = body.password;
    const kind = body.kind === 'default' ? 'default' : 'temporary';
    const table = role === 'admin' ? 'admins' : 'members';
    const { data: row, error } = await admin.from(table).select('*').eq('id', id).single();
    if (error) throw error;
    const email = `${row.mobile}@${LOGIN_DOMAIN}`;

    if (action === 'delete') {
      if (row.is_permanent) throw new Error('This is a permanent administrator and cannot be deleted');
      if (row.auth_user_id) await admin.auth.admin.deleteUser(row.auth_user_id);
      return json({ ok: true });
    }
    // default password = "Ytc@" + last 4 digits of the mobile number (same rule as the app)
    const defaultPw = (mobile: string) => 'Ytc@' + String(mobile).replace(/\D/g, '').slice(-4);
    let savedKind = kind;
    if (action === 'reset-default') {
      if (!me.is_permanent) throw new Error('Only the permanent administrator can reset a password to the default');
      password = defaultPw(row.mobile); savedKind = 'default';
    }
    if (action === 'set-password' || action === 'reset-default') {
      if (!password || password.length < 6) throw new Error('Password must have at least 6 characters');
      if (row.auth_user_id) {
        const { error: e } = await admin.auth.admin.updateUserById(row.auth_user_id, { email, password, email_confirm: true });
        if (e) throw e;
        await admin.from(table).update({ must_change_password: true }).eq('id', id);
      } else {
        let uid: string | null = null;
        const { data, error: e } = await admin.auth.admin.createUser({ email, password, email_confirm: true });
        if (e) {
          if (!/already|registered|exists/i.test(e.message)) throw e;
          // this login was created earlier (for example by hand in the dashboard): find it, set the password, and connect it
          for (let page = 1; page <= 20 && !uid; page++) {
            const { data: list } = await admin.auth.admin.listUsers({ page, perPage: 1000 });
            const found = list?.users?.find((u) => (u.email ?? '').toLowerCase() === email.toLowerCase());
            if (found) uid = found.id;
            if (!list?.users || list.users.length < 1000) break;
          }
          if (!uid) throw e;
          const { error: e2 } = await admin.auth.admin.updateUserById(uid, { password, email_confirm: true });
          if (e2) throw e2;
        } else uid = data.user.id;
        await admin.from(table).update({ auth_user_id: uid, must_change_password: true }).eq('id', id);
      }
      // remember the DEFAULT / TEMPORARY password that was issued (visible to the permanent admin only; cleared when the person changes it)
      await admin.from('login_accounts').upsert({ role: role === 'admin' ? 'admin' : 'member', person_id: id, name: row.name, mobile: row.mobile, login_created: true, temp_password: password, password_status: savedKind, updated_at: new Date().toISOString() }, { onConflict: 'role,person_id' });
      return json({ ok: true, password });
    }
    throw new Error('Unknown action');
  } catch (e) {
    return json({ error: (e as Error).message }, 400);
  }
});
