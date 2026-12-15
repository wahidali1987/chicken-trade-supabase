// Trader-only staff account creation. Staff never sign up themselves —
// only this function (running with the service role key, never exposed
// to the app) can create a new auth user, so a plain client insert into
// `staff` can never forge a login for someone else's business.
import { createClient } from 'jsr:@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

function mobileToEmail(mobile: string) {
  return `${mobile.trim()}@chickentrade.internal`;
}

Deno.serve(async (req) => {
  try {
    const authHeader = req.headers.get('Authorization') ?? '';
    const callerToken = authHeader.replace('Bearer ', '');

    // Verify the caller is a signed-in trader (not staff, not anonymous)
    // before doing anything with admin privileges.
    const asCaller = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: userData, error: userError } = await asCaller.auth.getUser(callerToken);
    if (userError || !userData.user) {
      return new Response(JSON.stringify({ error: 'Not authenticated' }), { status: 401 });
    }

    const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);
    const { data: trader } = await admin
      .from('traders')
      .select('id')
      .eq('id', userData.user.id)
      .maybeSingle();
    if (!trader) {
      return new Response(JSON.stringify({ error: 'Sirf trader hi staff add kar sakta hai' }), { status: 403 });
    }

    const { name, mobile, role, password } = await req.json();
    if (!name || !mobile || !role || !password) {
      return new Response(JSON.stringify({ error: 'Sab fields zaroori hain' }), { status: 400 });
    }

    const { data: created, error: createError } = await admin.auth.admin.createUser({
      email: mobileToEmail(mobile),
      password,
      email_confirm: true,
    });
    if (createError) {
      return new Response(JSON.stringify({ error: createError.message }), { status: 400 });
    }

    const { data: staffRow, error: insertError } = await admin
      .from('staff')
      .insert({ id: created.user.id, trader_id: trader.id, name, mobile, role })
      .select()
      .single();
    if (insertError) {
      await admin.auth.admin.deleteUser(created.user.id);
      return new Response(JSON.stringify({ error: insertError.message }), { status: 400 });
    }

    return new Response(JSON.stringify({ staff: staffRow }), {
      headers: { 'Content-Type': 'application/json' },
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: String(e) }), { status: 500 });
  }
});
