// Safepay sends payment results here (a "webhook"). There is no logged-in
// user, so instead every message must carry a valid signature made with
// our webhook secret. Even then the payment is double-checked by asking
// Safepay directly before an order is marked as paid.

import { createClient } from "npm:@supabase/supabase-js@2";
import { describeError, fetchTracker, verifyWebhookSignature } from "../_shared/safepay.ts";
import { settleTracker } from "../_shared/payments.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("Method not allowed", { status: 405 });

  const raw = await req.text();
  if (raw.length > 200_000) return new Response("Too large", { status: 413 });

  if (!(await verifyWebhookSignature(raw, req.headers.get("x-sfpy-signature")))) {
    console.warn("Rejected a webhook with a missing or wrong signature");
    return new Response("Invalid signature", { status: 401 });
  }

  // deno-lint-ignore no-explicit-any
  let event: any;
  try {
    event = JSON.parse(raw);
  } catch {
    return new Response("Invalid JSON", { status: 400 });
  }

  const type = String(event?.type ?? "");
  const data = event?.data ?? {};
  const tracker: string | null = typeof data.tracker === "string"
    ? data.tracker
    : typeof data.tracker?.token === "string" ? data.tracker.token : null;

  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
    auth: { persistSession: false },
  });

  try {
    if (tracker && type === "payment.succeeded") {
      await settleTracker(db, tracker);
    } else if (tracker && type === "payment.refunded") {
      const info = await fetchTracker(tracker);
      if (info.state === "TRACKER_REFUNDED") {
        const { error } = await db.rpc("record_gateway_refund", { p_tracker: tracker });
        if (error) throw error;
      }
    }
    // payment.failed and others: nothing changes. The order stays unpaid
    // and the customer can try again until its 30 minutes run out.
  } catch (e) {
    // Answer with an error so Safepay sends the message again later.
    console.error("Could not process a webhook", { type, tracker, error: describeError(e) });
    return new Response("Temporary error", { status: 500 });
  }

  // Keep a record of the message, without the customer's email address.
  if (data && typeof data === "object") delete data.customer_email;
  const { error: logError } = await db.from("payment_events").upsert(
    { token: typeof event?.token === "string" ? event.token : null, type, tracker, payload: event },
    { onConflict: "token", ignoreDuplicates: true },
  );
  if (logError) console.error("Could not log a webhook", logError.message);

  return new Response("ok", { status: 200 });
});
