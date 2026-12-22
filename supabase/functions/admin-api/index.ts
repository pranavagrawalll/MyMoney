import { createClient, type SupabaseClient, type User } from "https://esm.sh/@supabase/supabase-js@2";

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const allowedOrigins = new Set(
  (Deno.env.get("ADMIN_ALLOWED_ORIGINS") ?? "http://localhost:5000,http://127.0.0.1:5000")
    .split(",").map((origin) => origin.trim()).filter(Boolean),
);
const permissions = ["feedback", "users", "features", "website", "database"] as const;
type Permission = typeof permissions[number];

const dbTables: Record<string, { columns: string; order?: string; writable: string[] }> = {
  app_feedback: {
    columns: "id,user_id,feedback_type,rating,title,message,contact_email,created_at,status",
    order: "created_at",
    writable: ["status"],
  },
  user_profiles: {
    columns: "user_id,email,full_name,email_verified,phone_verified,created_at,updated_at",
    writable: [],
  },
};

function corsHeaders(origin: string | null): Headers {
  const headers = new Headers({
    "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Cache-Control": "no-store",
    "Vary": "Origin",
  });
  if (origin && allowedOrigins.has(origin)) {
    headers.set("Access-Control-Allow-Origin", origin);
  }
  return headers;
}

function jsonResponse(status: number, body: unknown, headers: Headers): Response {
  headers.set("Content-Type", "application/json; charset=utf-8");
  return new Response(JSON.stringify(body), { status, headers });
}

function errorMessage(error: unknown): string {
  return error instanceof Error ? error.message : "Request failed";
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isPermission(value: unknown): value is Permission {
  return typeof value === "string" && permissions.includes(value as Permission);
}

function tokenHasAal2(token: string): boolean {
  try {
    const encodedPayload = token.split(".")[1];
    if (!encodedPayload) return false;
    const base64 = encodedPayload.replace(/-/g, "+").replace(/_/g, "/");
    const padded = base64.padEnd(Math.ceil(base64.length / 4) * 4, "=");
    const payload = JSON.parse(atob(padded)) as { aal?: string };
    return payload.aal === "aal2";
  } catch (_) {
    return false;
  }
}

function createServiceClient(): SupabaseClient {
  return createClient(supabaseUrl, serviceRoleKey, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
}

async function logAudit(
  service: SupabaseClient,
  user: User,
  action: string,
  targetType: string,
  targetId: string | null,
  oldValue: unknown,
  newValue: unknown,
): Promise<void> {
  const { error } = await service.from("admin_audit_logs").insert({
    actor_id: user.id,
    actor_email: user.email ?? null,
    action,
    target_type: targetType,
    target_id: targetId,
    old_value: oldValue ?? null,
    new_value: newValue ?? null,
  });
  if (error) throw new Error(`Action completed but audit logging failed: ${error.message}`);
}

async function allAuthUsers(service: SupabaseClient) {
  const users = [];
  for (let page = 1; page <= 50; page += 1) {
    const { data, error } = await service.auth.admin.listUsers({ page, perPage: 1000 });
    if (error) throw error;
    users.push(...data.users);
    if (data.users.length < 1000) break;
  }
  return users;
}

async function handleAction(
  service: SupabaseClient,
  userClient: SupabaseClient,
  user: User,
  role: { is_super_admin: boolean; permissions: string[] },
  action: string,
  params: Record<string, unknown>,
  aal2: boolean,
): Promise<unknown> {
  const has = (permission: Permission) => role.is_super_admin || role.permissions.includes(permission);
  const requirePermission = (permission: Permission) => {
    if (!has(permission)) throw new Error("Forbidden: missing permission");
  };
  const requireSuperAdmin = () => {
    if (!role.is_super_admin) throw new Error("Forbidden: Super Admin only");
  };
  const requiredPermission: Record<string, Permission> = {
    list_feedback: "feedback",
    update_feedback_status: "feedback",
    delete_feedback: "feedback",
    list_users: "users",
    set_user_active_status: "users",
    query_table_safe: "database",
    update_row_safe: "database",
  };
  const superAdminActions = new Set([
    "list_admins", "upsert_admin", "remove_admin", "get_monitoring_overview",
  ]);
  const required = requiredPermission[action];
  if (required) requirePermission(required);
  if (superAdminActions.has(action)) requireSuperAdmin();
  if (action === "get_app_config" && !has("features") && !has("website")) {
    throw new Error("Forbidden: missing permission");
  }
  if (action === "get_dashboard_summary") {
    const summary: Record<string, unknown> = {
      permissions: role.is_super_admin ? [...permissions] : role.permissions,
      is_super_admin: role.is_super_admin,
    };
    if (!aal2) return summary;
    if (has("feedback")) {
      const { count, error } = await service.from("app_feedback").select("id", { count: "exact", head: true });
      if (error) throw error;
      summary.feedback_total = count ?? 0;
      const { count: pending, error: pendingError } = await service
        .from("app_feedback").select("id", { count: "exact", head: true }).eq("status", "new");
      if (pendingError) throw pendingError;
      summary.feedback_new = pending ?? 0;
    }
    if (has("users")) {
      const users = await allAuthUsers(service);
      const now = Date.now();
      summary.users_total = users.length;
      summary.users_suspended = users.filter((entry) =>
        entry.banned_until && new Date(entry.banned_until).getTime() > now
      ).length;
    }
    if (has("features") || has("website")) {
      const { data, error } = await service.from("app_config").select("key,value");
      if (error) throw error;
      summary.app_config = (data ?? []).filter((row) => {
        if (row.key === "public_site_live" || row.key === "maintenance_message") return has("website");
        return has("features");
      });
    }
    return summary;
  }

  switch (action) {
    case "list_feedback": {
      const status = typeof params.status === "string" ? params.status : "all";
      const search = typeof params.search === "string" ? params.search.trim() : "";
      let query = service.from("app_feedback").select("*").order("created_at", { ascending: false }).limit(200);
      if (["new", "reviewed", "resolved"].includes(status)) query = query.eq("status", status);
      const { data, error } = await query;
      if (error) throw error;
      return search ? (data ?? []).filter((row) =>
        String(row.title ?? "").toLowerCase().includes(search.toLowerCase()) ||
        String(row.message ?? "").toLowerCase().includes(search.toLowerCase())
      ) : data;
    }
    case "update_feedback_status": {
      const id = String(params.id ?? "");
      const status = params.status;
      if (!id || !["new", "reviewed", "resolved"].includes(String(status))) throw new Error("Invalid feedback update");
      const { data: oldRow, error: readError } = await service.from("app_feedback").select("*").eq("id", id).maybeSingle();
      if (readError) throw readError;
      if (!oldRow) throw new Error("Feedback not found");
      const { data, error } = await service.from("app_feedback").update({ status }).eq("id", id).select().single();
      if (error) throw error;
      await logAudit(service, user, action, "app_feedback", id, oldRow, data);
      return data;
    }
    case "delete_feedback": {
      const id = String(params.id ?? "");
      if (!id) throw new Error("Feedback id is required");
      const { data: oldRow, error: readError } = await service.from("app_feedback").select("*").eq("id", id).maybeSingle();
      if (readError) throw readError;
      if (!oldRow) throw new Error("Feedback not found");
      const { error } = await service.from("app_feedback").delete().eq("id", id);
      if (error) throw error;
      await logAudit(service, user, action, "app_feedback", id, oldRow, null);
      return { deleted: true };
    }
    case "list_users": {
      const search = typeof params.search === "string" ? params.search.trim().toLowerCase() : "";
      return (await allAuthUsers(service)).filter((entry) => !search ||
        (entry.email ?? "").toLowerCase().includes(search) || entry.id.includes(search))
        .map((entry) => ({
          id: entry.id,
          email: entry.email,
          created_at: entry.created_at,
          last_sign_in_at: entry.last_sign_in_at,
          banned_until: entry.banned_until,
          is_active: !entry.banned_until || new Date(entry.banned_until).getTime() <= Date.now(),
        })).slice(0, 200);
    }
    case "set_user_active_status": {
      const id = String(params.id ?? "");
      const active = params.active;
      if (!id || typeof active !== "boolean") throw new Error("User id and active status are required");
      const { data: before } = await service.auth.admin.getUserById(id);
      if (!before.user) throw new Error("User not found");
      const { data, error } = await service.auth.admin.updateUserById(id, {
        ban_duration: active ? "none" : "876000h",
      });
      if (error) throw error;
      await logAudit(service, user, action, "auth.users", id,
        { banned_until: before.user.banned_until }, { banned_until: data.user.banned_until });
      return { id, is_active: active };
    }
    case "get_app_config": {
      const { data, error } = await service.from("app_config").select("*").order("key");
      if (error) throw error;
      return (data ?? []).filter((row) => {
        if (row.key === "public_site_live" || row.key === "maintenance_message") return has("website");
        return has("features");
      });
    }
    case "update_app_config": {
      const key = String(params.key ?? "");
      const value = params.value;
      const requiredForKey: Record<string, Permission> = {
        public_site_live: "website",
        maintenance_message: "website",
        finance_news_enabled: "features",
        market_watch_enabled: "features",
      };
      const permission = requiredForKey[key];
      if (!permission || !has(permission)) throw new Error("Forbidden or unsupported app config key");
      if (key === "maintenance_message" && (typeof value !== "string" || value.length > 500)) throw new Error("Invalid maintenance message");
      if (key !== "maintenance_message" && typeof value !== "boolean") throw new Error("Config value must be boolean");
      const { data: oldRow, error: readError } = await service.from("app_config").select("*").eq("key", key).maybeSingle();
      if (readError) throw readError;
      const { data, error } = await service.from("app_config").upsert({
        key, value, updated_by: user.id,
      }).select().single();
      if (error) throw error;
      await logAudit(service, user, action, "app_config", key, oldRow, data);
      return data;
    }
    case "list_admins": {
      const { data, error } = await service.from("admin_roles").select("*").order("created_at");
      if (error) throw error;
      return data;
    }
    case "upsert_admin": {
      const email = String(params.email ?? "").trim().toLowerCase();
      const requestedPermissions = params.permissions;
      if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) ||
        !Array.isArray(requestedPermissions) || requestedPermissions.some((p) => !isPermission(p))) {
        throw new Error("A valid email and allowed permissions are required");
      }
      const existing = await service.from("admin_roles").select("*").eq("email", email).maybeSingle();
      if (existing.error) throw existing.error;
      if (existing.data?.is_super_admin) throw new Error("The Super Admin role is locked");
      let userId = existing.data?.user_id;
      if (typeof params.user_id === "string") {
        const { data: requestedUser, error: requestedUserError } = await service.auth.admin.getUserById(params.user_id);
        if (requestedUserError) throw requestedUserError;
        if (!requestedUser.user || requestedUser.user.email?.toLowerCase() !== email) {
          throw new Error("Admin email does not match the selected Auth user");
        }
        userId = requestedUser.user.id;
      }
      if (!userId) {
        const matchingUser = (await allAuthUsers(service)).find(
          (entry) => entry.email?.toLowerCase() === email,
        );
        userId = matchingUser?.id;
        if (!userId) {
          const { data: invitation, error } = await service.auth.admin.inviteUserByEmail(email, {
            redirectTo: Deno.env.get("ADMIN_INVITE_REDIRECT_URL") ?? undefined,
          });
          if (error) throw error;
          userId = invitation.user?.id;
        }
      }
      if (!userId) throw new Error("Could not resolve invited user");
      const row = {
        user_id: userId,
        email,
        display_name: typeof params.display_name === "string" ? params.display_name.trim().slice(0, 120) : null,
        permissions: [...new Set(requestedPermissions as Permission[])],
        is_active: params.is_active !== false,
        is_super_admin: false,
        created_by: existing.data?.created_by ?? user.id,
      };
      const { data, error } = await userClient.from("admin_roles").upsert(row, { onConflict: "user_id" }).select().single();
      if (error) throw error;
      await logAudit(service, user, action, "admin_roles", userId, existing.data, data);
      return data;
    }
    case "remove_admin": {
      const id = String(params.user_id ?? "");
      if (!id) throw new Error("Admin user id is required");
      const { data: oldRow, error: readError } = await service.from("admin_roles").select("*").eq("user_id", id).maybeSingle();
      if (readError) throw readError;
      if (!oldRow) throw new Error("Admin not found");
      if (oldRow.is_super_admin) throw new Error("The Super Admin role is locked");
      const { error } = await userClient.from("admin_roles").delete().eq("user_id", id);
      if (error) throw error;
      await logAudit(service, user, action, "admin_roles", id, oldRow, null);
      return { removed: true };
    }
    case "get_monitoring_overview": {
      const since = new Date(Date.now() - 86_400_000).toISOString();
      const [
        { data: health, error: healthError },
        { data: audit, error: auditError },
        { count: errorCount, error: errorCountError },
        { count: feedbackTotal, error: feedbackError },
        { count: feedbackNew, error: feedbackNewError },
        users,
      ] = await Promise.all([
        service.from("system_health_logs").select("*").order("created_at", { ascending: false }).limit(200),
        service.from("admin_audit_logs").select("*").order("created_at", { ascending: false }).limit(200),
        service.from("system_health_logs").select("id", { count: "exact", head: true }).eq("status", "error").gte("created_at", since),
        service.from("app_feedback").select("id", { count: "exact", head: true }),
        service.from("app_feedback").select("id", { count: "exact", head: true }).eq("status", "new"),
        allAuthUsers(service),
      ]);
      if (healthError) throw healthError;
      if (auditError) throw auditError;
      if (errorCountError) throw errorCountError;
      if (feedbackError) throw feedbackError;
      if (feedbackNewError) throw feedbackNewError;
      const now = Date.now();
      const usersSuspended = users.filter((entry) =>
        entry.banned_until && new Date(entry.banned_until).getTime() > now
      ).length;
      const healthSummary = Object.values((health ?? []).reduce((result: Record<string, unknown>, row) => {
        if (!result[row.service_name]) result[row.service_name] = row;
        return result;
      }, {}));
      return {
        services: healthSummary,
        recent_health: health,
        recent_audit: audit,
        users_total: users.length,
        users_active: users.length - usersSuspended,
        users_suspended: usersSuspended,
        feedback_total: feedbackTotal ?? 0,
        feedback_new: feedbackNew ?? 0,
        error_count_24h: errorCount ?? 0,
      };
    }
    case "query_table_safe": {
      const table = String(params.table ?? "");
      const rule = dbTables[table];
      if (!rule) throw new Error("Table is not allow-listed");
      const offset = Number.isInteger(params.offset) ? Math.max(0, Number(params.offset)) : 0;
      const limit = Number.isInteger(params.limit) ? Math.min(100, Math.max(1, Number(params.limit))) : 50;
      let query = service.from(table).select(rule.columns).range(offset, offset + limit - 1);
      if (rule.order) query = query.order(rule.order, { ascending: false });
      const { data, error } = await query;
      if (error) throw error;
      return { table, rows: data ?? [], offset, limit };
    }
    case "update_row_safe": {
      const table = String(params.table ?? "");
      const rule = dbTables[table];
      const id = String(params.id ?? "");
      const values = params.values;
      if (!rule || !id || !isRecord(values) || !Object.keys(values).length ||
        Object.keys(values).some((key) => !rule.writable.includes(key))) {
        throw new Error("Table, row id, or editable fields are invalid");
      }
      if (table === "app_feedback" && values.status !== undefined &&
        !["new", "reviewed", "resolved"].includes(String(values.status))) {
        throw new Error("Invalid feedback status");
      }
      const { data: oldRow, error: readError } = await service.from(table).select(rule.columns).eq("id", id).maybeSingle();
      if (readError) throw readError;
      if (!oldRow) throw new Error("Row not found");
      const { data, error } = await service.from(table).update(values).eq("id", id).select(rule.columns).single();
      if (error) throw error;
      await logAudit(service, user, action, table, id, oldRow, data);
      return data;
    }
    default:
      throw new Error("Unknown admin action");
  }
}

Deno.serve(async (request) => {
  const origin = request.headers.get("origin");
  const cors = corsHeaders(origin);
  if (origin && !allowedOrigins.has(origin)) return jsonResponse(403, { error: "Origin not allowed" }, cors);
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return jsonResponse(405, { error: "Method not allowed" }, cors);
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return jsonResponse(500, { error: "Admin API is not configured" }, cors);
  }

  try {
    const authorization = request.headers.get("authorization") ?? "";
    if (!authorization.startsWith("Bearer ")) return jsonResponse(401, { error: "Unauthorized" }, cors);
    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authorization } },
      auth: { autoRefreshToken: false, persistSession: false },
    });
    const accessToken = authorization.slice("Bearer ".length).trim();
    const { data: userData, error: authError } = await userClient.auth.getUser(accessToken);
    if (authError || !userData.user) return jsonResponse(401, { error: "Unauthorized" }, cors);
    const user = userData.user;
    const service = createServiceClient();
    const { data: role, error: roleError } = await service.from("admin_roles")
      .select("is_super_admin,permissions,is_active").eq("user_id", user.id).maybeSingle();
    if (roleError || !role || !role.is_active) return jsonResponse(403, { error: "Unauthorized: active admin account required" }, cors);

    let body: unknown;
    try {
      body = await request.json();
    } catch (_) {
      return jsonResponse(400, { error: "Invalid JSON body" }, cors);
    }
    if (!isRecord(body) || typeof body.action !== "string") return jsonResponse(400, { error: "An action is required" }, cors);
    const action = body.action;
    const params = isRecord(body.params) ? body.params : {};
    const superAdminActions = new Set(["list_admins", "upsert_admin", "remove_admin", "get_monitoring_overview"]);
    const aal2 = tokenHasAal2(accessToken);
    if ((action !== "get_dashboard_summary" || superAdminActions.has(action)) && !aal2) {
      return jsonResponse(403, { error: "MFA_REQUIRED", message: "Complete authenticator verification to continue." }, cors);
    }
    const result = await handleAction(service, userClient, user, role, action, params, aal2);
    return jsonResponse(200, { data: result }, cors);
  } catch (error) {
    const message = errorMessage(error);
    const status = message.startsWith("Forbidden") ? 403 :
      /not found/i.test(message) ? 404 : /invalid|required|allow-listed/i.test(message) ? 400 : 500;
    console.error("admin-api request failed", message);
    return jsonResponse(status, { error: message }, cors);
  }
});