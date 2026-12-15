// Sends waiting order-update emails (called every minute by the database,
// see send_pending_notifications in supabase/setup.sql section 8).
//
// There is no logged-in user: every call must carry the shared secret
// (header x-notify-secret, same value as the Vault secret notify_secret).
// Secrets: BREVO_API_KEY, NOTIFY_SENDER_EMAIL (a sender verified in Brevo),
// NOTIFY_SECRET, and optionally NOTIFY_SITE_URL for the link in the email.

import { createClient } from "npm:@supabase/supabase-js@2";
import { describeError } from "../_shared/safepay.ts";

function sameText(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

/** Text placed inside the HTML email must never be read as HTML. */
function escapeHtml(text: string): string {
  return text.replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!);
}

function emailHtml(firstName: string, title: string, body: string, siteUrl: string): string {
  const name = firstName.trim() ? `Hi ${escapeHtml(firstName.trim())},` : "Hi,";
  return `<!DOCTYPE html><html><body style="margin:0;background:#f4f5f7;font-family:Arial,sans-serif;color:#232323">
<table width="100%" cellpadding="0" cellspacing="0"><tr><td align="center" style="padding:24px">
<table width="100%" style="max-width:520px;background:#ffffff;border-radius:16px;padding:28px" cellpadding="0" cellspacing="0">
<tr><td style="font-size:22px;font-weight:bold;color:#4b68ff;padding-bottom:16px">T-Store</td></tr>
<tr><td style="font-size:18px;font-weight:bold;padding-bottom:12px">${escapeHtml(title)}</td></tr>
<tr><td style="font-size:15px;line-height:1.5;padding-bottom:8px">${name}</td></tr>
<tr><td style="font-size:15px;line-height:1.5;padding-bottom:24px">${escapeHtml(body)}</td></tr>
${siteUrl ? `<tr><td><a href="${escapeHtml(siteUrl)}" style="display:inline-block;background:#4b68ff;color:#ffffff;text-decoration:none;padding:12px 22px;border-radius:10px">View my orders</a></td></tr>` : ""}
<tr><td style="font-size:12px;color:#777;padding-top:24px">You get this email because you have an account at T-Store.
You can switch these emails off in the app: Profile &gt; Notifications.</td></tr>
</table></td></tr></table></body></html>`;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });

  const expected = Deno.env.get("NOTIFY_SECRET") ?? "";
  const given = req.headers.get("x-notify-secret") ?? "";
  if (!expected || !sameText(given, expected)) return new Response("Forbidden", { status: 403 });

  const apiKey = Deno.env.get("BREVO_API_KEY");
  const sender = Deno.env.get("NOTIFY_SENDER_EMAIL");
  if (!apiKey || !sender) {
    console.error("Missing BREVO_API_KEY or NOTIFY_SENDER_EMAIL");
    return new Response("Not configured", { status: 500 });
  }
  const siteUrl = Deno.env.get("NOTIFY_SITE_URL") ?? "";

  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });

  try {
    const { data: emails, error } = await db.rpc("claim_notifications", { p_limit: 20 });
    if (error) throw error;

    let sent = 0, failed = 0;
    for (const n of emails ?? []) {
      let ok = false;
      try {
        const res = await fetch("https://api.brevo.com/v3/smtp/email", {
          method: "POST",
          headers: { "api-key": apiKey, "Content-Type": "application/json", "Accept": "application/json" },
          body: JSON.stringify({
            sender: { name: "T-Store", email: sender },
            to: [{ email: n.email }],
            subject: n.title,
            htmlContent: emailHtml(n.firstName ?? "", n.title, n.body, siteUrl),
            textContent: `${n.title}\n\n${n.body}\n\nT-Store`,
          }),
          signal: AbortSignal.timeout(10000),
        });
        ok = res.ok;
        if (!ok) console.error("Brevo refused an email", { id: n.id, status: res.status });
      } catch (e) {
        console.error("Could not reach Brevo", { id: n.id, error: describeError(e) });
      }
      // 'sending' rows are retried later (up to 3 attempts) if this fails
      const { error: updateError } = await db.from("notifications")
        .update({ emailStatus: ok ? "sent" : "pending" })
        .eq("id", n.id);
      if (updateError) console.error("Could not update a notification", describeError(updateError));
      ok ? sent++ : failed++;
    }
    return new Response(JSON.stringify({ sent, failed }), { headers: { "Content-Type": "application/json" } });
  } catch (e) {
    console.error("Notify failed:", describeError(e));
    return new Response("Temporary error", { status: 500 });
  }
});
