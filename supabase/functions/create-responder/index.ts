
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// The service key is injected by Supabase. Nothing is pasted anywhere.
function serviceKey(): string {
  const direct = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (direct) return direct;
  const raw = Deno.env.get("SUPABASE_SECRET_KEYS"); // fallback for the new key system
  if (raw) {
    try {
      const first = Object.values(JSON.parse(raw))[0];
      if (typeof first === "string") return first;
    } catch (_) { /* fall through */ }
  }
  throw new Error("NO_SERVICE_KEY");
}

type Body = {
  email?: string;
  password?: string;
  full_name?: string;
  team_id?: string;
  role?: string;
  designation?: string;
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  let admin: SupabaseClient;
  try {
    admin = createClient(Deno.env.get("SUPABASE_URL")!, serviceKey(), {
      auth: { autoRefreshToken: false, persistSession: false },
    });
  } catch (e) {
    console.error("setup failed:", (e as Error).message);
    return json({ error: "Server is not configured correctly" }, 500);
  }

  // 1) Who is calling?
  const token = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!token) return json({ error: "Not signed in" }, 401);

  const { data: who, error: whoErr } = await admin.auth.getUser(token);
  if (whoErr || !who.user) return json({ error: "Not signed in" }, 401);

  // 2) Validate the input.
  let body: Body;
  try {
    body = await req.json();
  } catch (_) {
    return json({ error: "Invalid request" }, 400);
  }

  const email = (body.email ?? "").trim().toLowerCase();
  const password = body.password ?? "";
  const fullName = (body.full_name ?? "").trim();
  const teamId = (body.team_id ?? "").trim();
  const role = body.role;
  const designation = (body.designation ?? "").trim();

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return json({ error: "Enter a valid email address" }, 400);
  }
  if (password.length < 8) {
    return json({ error: "Password must be at least 8 characters" }, 400);
  }
  if (fullName.length < 2) return json({ error: "Enter the full name" }, 400);
  if (!/^[0-9a-f-]{36}$/i.test(teamId)) return json({ error: "Choose a team" }, 400);
  if (role !== "leader" && role !== "member") {
    return json({ error: "Role must be leader or member" }, 400);
  }

  // 3) Database checks (caller is a dispatcher, team exists, leader slot is free).
  const { error: preErr } = await admin.rpc("service_precheck_responder", {
    p_caller: who.user.id,
    p_team_id: teamId,
    p_is_leader: role === "leader",
  });
  if (preErr) {
    const m = preErr.message ?? "";
    if (m.includes("NOT_ALLOWED")) {
      return json({ error: "Only dispatchers can create responders" }, 403);
    }
    if (m.includes("TEAM_NOT_FOUND")) return json({ error: "Team not found" }, 404);
    if (m.includes("TEAM_HAS_LEADER")) {
      return json({ error: "This team already has a leader. Change the leader first." }, 409);
    }
    console.error("precheck failed:", m);
    return json(
      { error: "Could not verify your account on the server. Check the function logs." },
      500,
    );
  }

  // 4) Create the login.
  const { data: created, error: createErr } = await admin.auth.admin.createUser({
    email,
    password,
    email_confirm: true,
    user_metadata: { full_name: fullName },
  });
  if (createErr || !created.user) {
    const msg = createErr?.message ?? "Could not create the account";
    if (/already|registered|exists/i.test(msg)) {
      return json({ error: "This email is already registered" }, 409);
    }
    console.error("createUser failed:", msg);
    return json({ error: "Could not create the account" }, 400);
  }
  const userId = created.user.id;

  // 5) Attach to the team. Roll back the login if this fails.
  const { error: attachErr } = await admin.rpc("service_attach_responder", {
    p_user_id: userId,
    p_team_id: teamId,
    p_is_leader: role === "leader",
    p_designation: designation,
    p_full_name: fullName,
  });
  if (attachErr) {
    await admin.auth.admin.deleteUser(userId);
    const m = attachErr.message ?? "";
    if (m.includes("TEAM_HAS_LEADER")) {
      return json({ error: "This team already has a leader. Change the leader first." }, 409);
    }
    if (m.includes("TEAM_NOT_FOUND")) return json({ error: "Team not found" }, 404);
    console.error("attach failed:", m);
    return json({ error: "Could not add the responder to the team" }, 400);
  }

  return json({ user_id: userId, email });
});