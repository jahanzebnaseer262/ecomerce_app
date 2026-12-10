// Turning Safepay's answer about a payment into the order's status.
// Used by both the webhook and the app's "check payment" requests, so an
// order is updated even if one of them never arrives.

import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import { describeError, fetchTracker, refundPayment } from "./safepay.ts";

/**
 * Look up one payment at Safepay and update the order.
 * Returns 'paid', 'already_paid', 'refunded', 'refund_failed', or
 * Safepay's state when the payment is not complete (e.g. TRACKER_STARTED).
 */
export async function settleTracker(db: SupabaseClient, tracker: string): Promise<string> {
  const info = await fetchTracker(tracker);
  if (info.state !== "TRACKER_ENDED") return info.state || "unknown";

  const { data: attempt, error } = await db
    .from("payment_attempts")
    .select("amount, currency")
    .eq("tracker", tracker)
    .maybeSingle();
  if (error) throw error;
  if (!attempt) return "unknown_tracker";

  // The amount was fixed by our server when the payment started; check
  // that Safepay reports the same (in cents, or in dollars).
  const cents = Number(attempt.amount);
  const amountOk = info.amount === null ||
    ((Math.round(info.amount) === cents || Math.round(info.amount * 100) === cents) &&
      (info.currency ?? attempt.currency).toUpperCase() === String(attempt.currency).toUpperCase());
  if (!amountOk) {
    console.warn("Payment amount does not match", { tracker, expected: cents, reported: info.amount });
  }

  const { data: result, error: confirmError } = await db.rpc("confirm_card_payment", {
    p_tracker: tracker,
    p_amount_ok: amountOk,
  });
  if (confirmError) throw confirmError;

  if (result === "refund_needed") {
    let ok = false;
    try {
      await refundPayment(tracker, cents);
      ok = true;
    } catch (e) {
      console.error("Automatic refund failed", { tracker, error: describeError(e) });
    }
    const { error: finishError } = await db.rpc("finish_refund", { p_tracker: tracker, p_ok: ok });
    if (finishError) throw finishError;
    return ok ? "refunded" : "refund_failed";
  }
  return String(result);
}
