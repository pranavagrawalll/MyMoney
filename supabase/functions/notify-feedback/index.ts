import { serve } from "https://deno.land/std@0.224.0/http/server.ts";

const RESEND_API_KEY = Deno.env.get("RESEND_API_KEY");
const FEEDBACK_TO_EMAIL = Deno.env.get("FEEDBACK_TO_EMAIL");
const WEBHOOK_SECRET = Deno.env.get("FEEDBACK_WEBHOOK_SECRET");

function escapeHtml(value: unknown): string {
  return String(value ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#39;");
}

serve(async (req) => {
  if (req.method !== "POST") {
    return new Response("Method not allowed", { status: 405 });
  }

  // Verify the request came from your Supabase Database Webhook
  const secret = req.headers.get("x-webhook-secret");
  if (!WEBHOOK_SECRET || secret !== WEBHOOK_SECRET) {
    return new Response("Unauthorized", { status: 401 });
  }

  try {
    const payload = await req.json();
    const record = payload.record ?? payload;

    const type = record.feedback_type ?? record.type ?? "Feedback";
    const rating =
      record.rating !== null && record.rating !== undefined && record.rating !== ""
        ? `${record.rating}/5`
        : "Not given";
    const title = record.title ?? "(No title)";
    const details =
      record.description ??
      record.message ??
      record.details ??
      record.body ??
      record.content ??
      "No description provided.";
    const allowFollowUp =
      record.allow_follow_up ?? record.contact_allowed ?? false ? "Yes" : "No";
    const contactEmail =
      record.contact_email ?? record.email ?? record.follow_up_email ?? "Not provided";
    const createdAt = record.created_at ?? new Date().toISOString();

    const html = `
      <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; line-height: 1.5; color: #1a1a1a;">
        <h2 style="color: #064635; margin-bottom: 8px;">New MyMoney Feedback</h2>
        <p style="margin: 4px 0;"><strong>Type:</strong> ${escapeHtml(type)}</p>
        <p style="margin: 4px 0;"><strong>Rating:</strong> ${escapeHtml(rating)}</p>
        <p style="margin: 4px 0;"><strong>Title:</strong> ${escapeHtml(title)}</p>
        <p style="margin: 4px 0;"><strong>Follow-up allowed:</strong> ${escapeHtml(allowFollowUp)} (${escapeHtml(contactEmail)})</p>
        <p style="margin: 4px 0;"><strong>Submitted at:</strong> ${escapeHtml(createdAt)}</p>
        <hr style="border: none; border-top: 1px solid #e5e5e5; margin: 16px 0;" />
        <p style="white-space: pre-wrap; margin: 0;">${escapeHtml(details)}</p>
      </div>
    `;

    const res = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${RESEND_API_KEY}`,
      },
      body: JSON.stringify({
        from: "MyMoney Feedback <onboarding@resend.dev>",
        to: [FEEDBACK_TO_EMAIL],
        subject: `[MyMoney ${type}] ${title}`,
        html,
      }),
    });

    if (!res.ok) {
      const errText = await res.text();
      console.error("Resend error:", errText);
      return new Response("Email send failed", { status: 500 });
    }

    return new Response(JSON.stringify({ ok: true }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (err) {
    console.error("Webhook error:", err);
    return new Response("Bad request", { status: 400 });
  }
});