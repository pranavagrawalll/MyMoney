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

class AdminApiError extends Error {
  constructor(message: string, readonly status: number) {
    super(message);
  }
}

let publicTablesCache: { expiresAt: number; tables: Array<{ name: string; columns: string[] }> } | null = null;

function databaseError(error: unknown): AdminApiError {
  const value = isRecord(error) ? error : {};
  const code = typeof value.code === "string" ? value.code : "";
  const message = typeof value.message === "string" ? value.message : String(error);
  const details = typeof value.details === "string" ? value.details : "";
  const hint = typeof value.hint === "string" ? value.hint : "";
  const status = typeof value.status === "number" ? value.status :
    code === "42501" ? 403 : code === "42P01" || code === "PGRST205" ? 404 :
    code === "42703" || code === "PGRST204" ? 400 : code === "PGRST116" ? 406 : 500;
  return new AdminApiError(
    [message, code && `code ${code}`, details && `details: ${details}`, hint && `hint: ${hint}`]
      .filter(Boolean).join(" · "),
    status,
  );
}

async function postgrestResponseError(response: Response, fallback: string): Promise<AdminApiError> {
  const body = await response.text();
  let payload: Record<string, unknown> = {};
  try {
    const parsed: unknown = JSON.parse(body);
    if (isRecord(parsed)) payload = parsed;
  } catch (_) {
    // Keep a plain-text PostgREST or proxy error readable.
  }
  const message = typeof payload.message === "string" ? payload.message :
    typeof payload.error === "string" ? payload.error : body || `${fallback}: ${response.statusText}`;
  const detail = [
    typeof payload.code === "string" && `code ${payload.code}`,
    typeof payload.details === "string" && `details: ${payload.details}`,
    typeof payload.hint === "string" && `hint: ${payload.hint}`,
  ].filter(Boolean).join(" · ");
  return new AdminApiError(detail ? `${message} · ${detail}` : message, response.status);
}

async function listPublicTables(): Promise<Array<{ name: string; columns: string[] }>> {
  if (publicTablesCache && publicTablesCache.expiresAt > Date.now()) return publicTablesCache.tables;

  const response = await fetch(`${supabaseUrl}/rest/v1/`, {
    headers: {
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
      Accept: "application/openapi+json",
      "Accept-Profile": "public",
    },
  });
  if (!response.ok) throw await postgrestResponseError(response, "Could not list public tables");
  const spec: unknown = await response.json();
  if (!isRecord(spec) || !isRecord(spec.paths) || !isRecord(spec.definitions)) {
    throw new AdminApiError("PostgREST returned an invalid public schema description", 502);
  }

  const tables = Object.entries(spec.paths).flatMap(([path, operations]) => {
    const name = path.replace(/^\//, "");
    if (!/^[a-zA-Z_][a-zA-Z0-9_]*$/.test(name) || !isRecord(operations) || !operations.get) return [];
    const definition = spec.definitions[name];
    const properties = isRecord(definition) && isRecord(definition.properties) ? definition.properties : {};
    return [{ name, columns: Object.keys(properties) }];
  }).sort((left, right) => left.name.localeCompare(right.name));

  publicTablesCache = { expiresAt: Date.now() + 60_000, tables };
  return tables;
}

function corsHeaders(origin: string | null): Headers {
  const headers = new Headers({
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
    "Cache-Control": "no-store",
    "Vary": "Origin",
  });
  if (origin && isAllowedOrigin(origin)) {
    headers.set("Access-Control-Allow-Origin", allowedOrigins.has("*") ? "*" : origin);
  }
  return headers;
}

function isAllowedOrigin(origin: string): boolean {
  return allowedOrigins.has("*") || allowedOrigins.has(origin) ||
    origin === "https://mymoney-admin.vercel.app" ||
    /^https:\/\/mymoney-admin-[a-z0-9-]+\.vercel\.app$/i.test(origin) ||
    /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
}

function jsonResponse(status: number, body: unknown, headers: Headers): Response {
  headers.set("Content-Type", "application/json; charset=utf-8");
  return new Response(JSON.stringify(body), { status, headers });
}

function errorMessage(error: unknown): string {
  if (error instanceof Error) return error.message;
  if (isRecord(error) && typeof error.message === "string") return error.message;
  return String(error);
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
    delete_user: "users",
    list_public_tables: "database",
    query_table_safe: "database",
    update_row_safe: "database",
    market_usage_summary: "database",
    get_feature_analytics: "feedback",
  };
  const superAdminActions = new Set([
    "list_admins", "upsert_admin", "remove_admin", "send_admin_password_reset", "get_monitoring_overview",
    "list_storage_buckets", "list_storage_objects",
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
      const users = (await allAuthUsers(service)).filter((entry) => !search ||
        (entry.email ?? "").toLowerCase().includes(search) || entry.id.includes(search))
        .map((entry) => ({
          id: entry.id,
          email: entry.email,
          created_at: entry.created_at,
          last_sign_in_at: entry.last_sign_in_at,
          banned_until: entry.banned_until,
          is_active: !entry.banned_until || new Date(entry.banned_until).getTime() <= Date.now(),
          is_super_admin: false,
        }));
      const { data: adminRoles, error: rolesError } = await service.from("admin_roles")
        .select("user_id,is_super_admin");
      if (rolesError) throw rolesError;
      const superAdmins = new Set((adminRoles ?? []).filter((row) => row.is_super_admin).map((row) => row.user_id));
      for (const entry of users) entry.is_super_admin = superAdmins.has(entry.id);
      const active = users.filter((entry) => entry.is_active).length;
      return {
        users: users.slice(0, 500),
        counts: { all: users.length, active, suspended: users.length - active },
        truncated: users.length > 500,
      };
    }
    case "set_user_active_status": {
      const id = String(params.id ?? "");
      const active = params.active;
      if (!id || typeof active !== "boolean") throw new Error("User id and active status are required");
      const { data: adminRole, error: roleLookupError } = await service.from("admin_roles")
        .select("is_super_admin").eq("user_id", id).maybeSingle();
      if (roleLookupError) throw roleLookupError;
      if (adminRole?.is_super_admin) throw new AdminApiError("The Super Admin account is locked", 403);
      const { data: before } = await service.auth.admin.getUserById(id);
      if (!before.user) throw new Error("User not found");
      if (id === user.id) throw new AdminApiError("You cannot suspend your own signed-in admin account", 403);
      const { data, error } = await service.auth.admin.updateUserById(id, {
        ban_duration: active ? "none" : "876000h",
      });
      if (error) throw error;
      await logAudit(service, user, action, "auth.users", id,
        { banned_until: before.user.banned_until }, { banned_until: data.user.banned_until });
      return { id, is_active: active };
    }
    case "delete_user": {
      const id = String(params.id ?? "");
      if (!id) throw new Error("User id is required");
      if (id === user.id) throw new AdminApiError("You cannot delete your own signed-in admin account", 403);
      const { data: targetRole, error: roleLookupError } = await service.from("admin_roles")
        .select("is_super_admin,email").eq("user_id", id).maybeSingle();
      if (roleLookupError) throw roleLookupError;
      if (targetRole?.is_super_admin) throw new AdminApiError("The Super Admin account is locked", 403);
      const { data: target, error: userLookupError } = await service.auth.admin.getUserById(id);
      if (userLookupError) throw userLookupError;
      if (!target.user) throw new Error("User not found");
      const { error } = await service.auth.admin.deleteUser(id);
      if (error) throw error;
      await logAudit(service, user, action, "auth.users", id,
        { email: target.user.email, created_at: target.user.created_at }, null);
      return { id, deleted: true };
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
        suggestions_enabled: "features",
        ai_chatbot_enabled: "features",
        budget_planner_enabled: "features",
        refund_tracker_enabled: "features",
        autopay_reminders_enabled: "features",
        bank_import_enabled: "features",
        sms_autodetect_enabled: "features",
        emergency_payments_enabled: "features",
        calendar_view_enabled: "features",
        investments_enabled: "features",
        cloud_sync_enabled: "features",
        smart_calculator_enabled: "features",
        duplicate_charge_tracker_enabled: "features",
        bill_scan_and_attach_enabled: "features",
        mymoney_coins_enabled: "features",
        news_feed_enabled: "features",
        passkey_login_enabled: "features",
        help_support_enabled: "features",
        custom_categories_enabled: "features",
        hide_amounts_enabled: "features",
        transaction_templates_enabled: "features",
        group_splitting_enabled: "features",
        qr_invites_enabled: "features",
        contacts_discovery_enabled: "features",
        lending_balance_sync_enabled: "features",
        overlay_popups_enabled: "features",
        mandatory_app_lock_enabled: "features",
        sync_interval_minutes: "features",
        remote_config_version: "features",
        push_mode: "features",
        last_pushed_at: "features",
        remote_push_note: "features",
        force_update_enabled: "features",
        min_supported_version: "features",
        latest_app_version: "features",
        force_update_message: "features",
        force_update_download_url: "features",
        remote_announcement_banner: "features",
        remote_copy_overrides: "features",
        remote_theme_overrides: "features",
        remote_layout_defaults: "features",
        remote_feature_badges: "features",
        remote_student_offers: "features",
      };
      const stringKeys = new Set([
        "maintenance_message",
        "push_mode",
        "last_pushed_at",
        "remote_push_note",
        "min_supported_version",
        "latest_app_version",
        "force_update_message",
        "force_update_download_url",
        "remote_announcement_banner",
      ]);
      const objectKeys = new Set([
        "remote_copy_overrides",
        "remote_theme_overrides",
        "remote_layout_defaults",
        "remote_feature_badges",
      ]);
      const arrayKeys = new Set(["remote_student_offers"]);
      const permission = requiredForKey[key];
      if (!permission || !has(permission)) throw new Error("Forbidden or unsupported app config key");
      if (key === "maintenance_message" && (typeof value !== "string" || value.length > 500)) throw new Error("Invalid maintenance message");
      if (key === "sync_interval_minutes") {
        if (typeof value !== "number" || !Number.isFinite(value) || value < 1 || value > 60) {
          throw new Error("sync_interval_minutes must be between 1 and 60");
        }
      } else if (key === "remote_config_version") {
        if (typeof value !== "number" || !Number.isFinite(value) || value < 1) {
          throw new Error("remote_config_version must be a positive number");
        }
      } else if (stringKeys.has(key)) {
        if (typeof value !== "string" || value.length > 2000) {
          throw new Error(`Invalid string value for ${key}`);
        }
        if (key === "push_mode" && value !== "live_push" && value !== "force_update") {
          throw new Error("push_mode must be 'live_push' or 'force_update'");
        }
      } else if (objectKeys.has(key)) {
        if (!isRecord(value)) {
          throw new Error(`${key} must be a JSON object`);
        }
      } else if (arrayKeys.has(key)) {
        if (!Array.isArray(value)) {
          throw new Error(`${key} must be a JSON array`);
        }
      } else if (typeof value !== "boolean") {
        throw new Error("Config value must be boolean");
      }
      const { data: oldRow, error: readError } = await service.from("app_config").select("*").eq("key", key).maybeSingle();
      if (readError) throw readError;
      const { data, error } = await service.from("app_config").upsert({
        key, value, updated_by: user.id,
      }).select().single();
      if (error) throw error;
      await logAudit(service, user, action, "app_config", key, oldRow, data);
      return data;
    }
    case "publish_live_push": {
      if (!has("features")) throw new Error("Forbidden: missing features permission");
      const updates = isRecord(params.updates) ? params.updates : {};
      const allowedLiveKeys = new Set([
        "push_mode",
        "remote_push_note",
        "force_update_enabled",
        "min_supported_version",
        "latest_app_version",
        "force_update_message",
        "force_update_download_url",
        "remote_announcement_banner",
        "remote_copy_overrides",
        "remote_theme_overrides",
        "remote_layout_defaults",
        "remote_feature_badges",
        "remote_student_offers",
      ]);
      const { data: existingVerRow } = await service
        .from("app_config")
        .select("value")
        .eq("key", "remote_config_version")
        .maybeSingle();
      const prevVersion = typeof existingVerRow?.value === "number" ? existingVerRow.value : 0;
      const nextVersion = prevVersion + 1;
      const nowIso = new Date().toISOString();
      const rows: Array<{ key: string; value: unknown; updated_by: string }> = [
        { key: "remote_config_version", value: nextVersion, updated_by: user.id },
        { key: "last_pushed_at", value: nowIso, updated_by: user.id },
      ];
      for (const [k, v] of Object.entries(updates)) {
        if (!allowedLiveKeys.has(k)) continue;
        rows.push({ key: k, value: v, updated_by: user.id });
      }
      const { error } = await service.from("app_config").upsert(rows);
      if (error) throw error;
      await logAudit(service, user, action, "app_config", "live_push_bundle", { version: prevVersion }, { version: nextVersion, pushed_at: nowIso, keys: rows.map((r) => r.key) });
      return { remote_config_version: nextVersion, last_pushed_at: nowIso, updated_keys: rows.map((r) => r.key) };
    }
    case "get_feature_analytics": {
      const { data: feedbackRows, error: fbError } = await service
        .from("app_feedback")
        .select("id,feedback_type,title,message,status,created_at,contact_email")
        .order("created_at", { ascending: false })
        .limit(200);
      if (fbError) throw fbError;

      const helpTickets = (feedbackRows ?? [])
        .filter((row) => {
          const type = String(row.feedback_type ?? "").toLowerCase();
          const msg = String(row.message ?? "");
          return type.includes("support") || type.includes("help") || msg.includes("MM-SUP-");
        })
        .map((row) => {
          const msg = String(row.message ?? "");
          const refMatch = msg.match(/MM-SUP-[A-Z0-9-]+/i);
          const categoryMatch = msg.match(/Category:\s*(.+)/i);
          const bullets = msg
            .split(/\r?\n/)
            .map((line) => line.trim())
            .filter((line) => /^[-•*]\s+/.test(line))
            .map((line) => line.replace(/^[-•*]\s+/, ""));
          return {
            id: row.id,
            reference_id: refMatch ? refMatch[0].toUpperCase() : `MM-SUP-${String(row.id ?? "").replaceAll("-", "").slice(0, 6).toUpperCase()}`,
            category: categoryMatch ? categoryMatch[1].trim() : String(row.feedback_type ?? "Support"),
            title: row.title ?? "Support Ticket",
            bullets,
            status: row.status ?? "new",
            created_at: row.created_at,
          };
        });

      const coinsSummary = {
        total_coins_issued: 0,
        scans_count: 0,
        duplicate_blocks: 0,
        reversals: 0,
        recent_events: [] as Array<Record<string, unknown>>,
      };
      try {
        const { data: coinsRows, error: coinsErr } = await service
          .from("coins_ledger_events")
          .select("id,event_type,amount,reason,source,created_at")
          .order("created_at", { ascending: false })
          .limit(200);
        if (!coinsErr && coinsRows) {
          for (const row of coinsRows) {
            const type = String(row.event_type ?? "");
            const amt = Number(row.amount ?? 0);
            if (type === "issued" || amt > 0) coinsSummary.total_coins_issued += Math.max(0, amt);
            if (type === "scan") coinsSummary.scans_count += 1;
            if (type === "duplicate_block") coinsSummary.duplicate_blocks += 1;
            if (type === "reversal") coinsSummary.reversals += 1;
          }
          coinsSummary.recent_events = coinsRows.slice(0, 30);
        }
      } catch (_) {
        // Table not migrated yet; keep safe zeroed metadata.
      }

      const duplicateSummary = {
        flagged_count: 0,
        merged_count: 0,
        pending_count: 0,
        received_count: 0,
      };
      try {
        const { data: dupRows, error: dupErr } = await service
          .from("duplicate_charge_stats")
          .select("event_type,amount")
          .limit(500);
        if (!dupErr && dupRows) {
          for (const row of dupRows) {
            const type = String(row.event_type ?? "");
            if (type === "flagged") duplicateSummary.flagged_count += 1;
            if (type === "merged") duplicateSummary.merged_count += 1;
            if (type === "pending") duplicateSummary.pending_count += 1;
            if (type === "received") duplicateSummary.received_count += 1;
          }
        }
      } catch (_) {
        // Table not migrated yet; keep safe zeroed metadata.
      }

      const billScanSummary = {
        scanned_count: 0,
        attached_count: 0,
        total_events: 0,
      };
      try {
        const { data: billRows, error: billErr } = await service
          .from("bill_scan_usage_events")
          .select("event_type")
          .limit(500);
        if (!billErr && billRows) {
          billScanSummary.total_events = billRows.length;
          for (const row of billRows) {
            const type = String(row.event_type ?? "");
            if (type === "scanned") billScanSummary.scanned_count += 1;
            if (type === "attached") billScanSummary.attached_count += 1;
          }
        }
      } catch (_) {
        // Table not migrated yet; keep safe zeroed metadata.
      }

      return {
        help_tickets: helpTickets,
        coins_summary: coinsSummary,
        duplicate_summary: duplicateSummary,
        bill_scan_summary: billScanSummary,
      };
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
    case "send_admin_password_reset": {
      const id = String(params.user_id ?? "");
      if (!id) throw new Error("Admin user id is required");
      if (id === user.id) throw new AdminApiError("Use Change Password to update your own password", 403);
      const { data: targetRole, error: roleError } = await service.from("admin_roles")
        .select("email,is_super_admin").eq("user_id", id).maybeSingle();
      if (roleError) throw roleError;
      if (!targetRole) throw new Error("Sub-admin not found");
      if (targetRole.is_super_admin) throw new AdminApiError("The Super Admin account is locked", 403);
      const { error } = await userClient.auth.resetPasswordForEmail(targetRole.email, {
        redirectTo: Deno.env.get("ADMIN_PASSWORD_RESET_REDIRECT_URL") ?? undefined,
      });
      if (error) throw error;
      await logAudit(service, user, action, "admin_roles", id,
        { email: targetRole.email }, { reset_email_sent: true });
      return { sent: true };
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
      const tables = await listPublicTables();
      const metadata = tables.find((entry) => entry.name === table);
      if (!metadata) throw new AdminApiError("Table is not an accessible public table", 404);
      const rule = dbTables[table] ?? { columns: "*", order: undefined, writable: [] };
      const offset = Number.isInteger(params.offset) ? Math.max(0, Number(params.offset)) : 0;
      const limit = Number.isInteger(params.limit) ? Math.min(100, Math.max(1, Number(params.limit))) : 50;
      const orderColumn = rule.order ?? (metadata.columns.includes("created_at") ? "created_at" :
        metadata.columns.includes("updated_at") ? "updated_at" : metadata.columns.includes("id") ? "id" : undefined);
      const query = new URLSearchParams({ select: "*", offset: String(offset), limit: String(limit + 1) });
      if (orderColumn) query.set("order", `${orderColumn}.desc`);
      const response = await fetch(`${supabaseUrl}/rest/v1/${encodeURIComponent(table)}?${query}`, {
        headers: {
          apikey: serviceRoleKey,
          Authorization: `Bearer ${serviceRoleKey}`,
          Accept: "application/json",
          "Accept-Profile": "public",
        },
      });
      if (!response.ok) throw await postgrestResponseError(response, `Could not read table ${table}`);
      const rows: unknown = await response.json();
      if (!Array.isArray(rows)) throw new AdminApiError(`Unexpected response while reading table ${table}`, 502);
      const columns = metadata.columns.length ? metadata.columns : rows.length && isRecord(rows[0]) ? Object.keys(rows[0]) : [];
      return { table, columns, rows: rows.slice(0, limit), offset, limit, has_more: rows.length > limit };
    }
    case "list_storage_buckets": {
      requireSuperAdmin();
      const { data, error } = await service.storage.listBuckets();
      if (error) throw error;
      return (data ?? []).map((bucket) => ({
        id: bucket.id,
        name: bucket.name,
        public: bucket.public,
        file_size_limit: bucket.file_size_limit,
        allowed_mime_types: bucket.allowed_mime_types,
        created_at: bucket.created_at,
        updated_at: bucket.updated_at,
      }));
    }
    case "list_storage_objects": {
      requireSuperAdmin();
      const bucket = String(params.bucket ?? "");
      const path = typeof params.path === "string" ? params.path.trim().replace(/^\/+|\/+$/g, "") : "";
      if (!bucket || bucket.length > 100 || path.length > 1024 || path.split("/").includes("..")) {
        throw new Error("A valid storage bucket and path are required");
      }
      const offset = Number.isInteger(params.offset) ? Math.max(0, Number(params.offset)) : 0;
      const limit = Number.isInteger(params.limit) ? Math.min(100, Math.max(1, Number(params.limit))) : 100;
      const { data, error } = await service.storage.from(bucket).list(path, {
        limit: limit + 1,
        offset,
        sortBy: { column: "name", order: "asc" },
      });
      if (error) throw error;
      const objects = data ?? [];
      return {
        bucket,
        path,
        objects: objects.slice(0, limit),
        offset,
        limit,
        has_more: objects.length > limit,
      };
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
      if (readError) throw databaseError(readError);
      if (!oldRow) throw new Error("Row not found");
      const { data, error } = await service.from(table).update(values).eq("id", id).select(rule.columns).single();
      if (error) throw databaseError(error);
      await logAudit(service, user, action, table, id, oldRow, data);
      return data;
    }
    case "list_public_tables": {
      return await listPublicTables();
    }
    case "market_usage_summary": {
      const days = Number.isInteger(params.days)
        ? Math.min(90, Math.max(1, Number(params.days)))
        : 30;
      const since = new Date(Date.now() - days * 24 * 60 * 60 * 1000).toISOString();
      const { data, error } = await service.rpc("admin_market_usage_summary", {
        p_since: since,
      });
      if (error) throw databaseError(error);
      return data ?? [];
    }
    default:
      throw new Error("Unknown admin action");
  }
}

Deno.serve(async (request) => {
  const origin = request.headers.get("origin");
  const cors = corsHeaders(origin);
  if (request.method === "OPTIONS") return new Response(null, { status: 204, headers: cors });
  if (origin && !isAllowedOrigin(origin)) return jsonResponse(403, { error: "Origin not allowed" }, cors);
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
    const superAdminActions = new Set([
      "list_admins", "upsert_admin", "remove_admin", "send_admin_password_reset", "get_monitoring_overview",
      "list_storage_buckets", "list_storage_objects",
    ]);
    const aal2 = tokenHasAal2(accessToken);
    if ((action !== "get_dashboard_summary" || superAdminActions.has(action)) && !aal2) {
      return jsonResponse(403, { error: "MFA_REQUIRED", message: "Complete authenticator verification to continue." }, cors);
    }
    const result = await handleAction(service, userClient, user, role, action, params, aal2);
    return jsonResponse(200, { data: result }, cors);
  } catch (error) {
    const message = errorMessage(error);
    const status = error instanceof AdminApiError ? error.status : message.startsWith("Forbidden") ? 403 :
      /not found/i.test(message) ? 404 : /invalid|required|allow-listed/i.test(message) ? 400 : 500;
    console.error("admin-api request failed", message);
    return jsonResponse(status, { error: message }, cors);
  }
});