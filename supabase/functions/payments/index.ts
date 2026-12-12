// Card payments for the app (requires a logged-in user).
// POST { action: "start", orderId, returnUrl? }
//   -> { paymentStatus, status, expiresAt, checkoutUrl }  (Safepay's payment page)
// POST { action: "check", orderId }
//   -> { paymentStatus, status, expiresAt }  (asks Safepay about recent payments first)
// The amount always comes from the order in the database, never from the app.

import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import { checkoutUrl, createCheckoutToken, createTracker, CURRENCY, describeError } from "../_shared/safepay.ts";
import { settleTracker } from "../_shared/payments.ts";

const MAX_ATTEMPTS_PER_ORDER = 10;
/** Ask Safepay about the same payment at most once per this time. */
const CHECK_INTERVAL_MS = 3000;
/** No new payment page when less time than this is left to pay. */
const MIN_TIME_TO_PAY_MS = 2 * 60 * 1000;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function reply(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

interface Order {
  id: string;
  userId: string;
  status: string;
  paymentMethod: string;
  paymentStatus: string;
  paymentExpiresAt: string | null;
  total: number;
}

async function loadOrder(db: SupabaseClient, orderId: string): Promise<Order | null> {
  const { data, error } = await db
    .from("orders")
    .select('id, "userId", status, "paymentMethod", "paymentStatus", "paymentExpiresAt", total')
    .eq("id", orderId)
    .maybeSingle();
  if (error) throw error;
  return data as Order | null;
}

function summary(order: Order) {
  return {
    paymentStatus: order.paymentStatus,
    status: order.status,
    expiresAt: order.paymentExpiresAt,
  };
}

/** Only send customers back to the app's own addresses (set in APP_RETURN_ORIGINS). */
function allowedReturnUrl(value: unknown): string | undefined {
  if (typeof value !== "string" || value.length > 500) return undefined;
  try {
    const url = new URL(value);
    const allowed = (Deno.env.get("APP_RETURN_ORIGINS") ?? "")
      .split(",").map((s) => s.trim()).filter(Boolean);
    if ((url.protocol === "https:" || url.protocol === "http:") && allowed.includes(url.origin)) {
      return url.toString();
    }
  } catch {
    // not a valid address
  }
  return undefined;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "Method not allowed." });

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const userClient = createClient(supabaseUrl, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
      auth: { persistSession: false },
    });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) return reply(401, { error: "Please log in again." });

    // deno-lint-ignore no-explicit-any
    let body: any;
    try {
      body = await req.json();
    } catch {
      return reply(400, { error: "Invalid request." });
    }
    const action = body?.action;
    const orderId = body?.orderId;
    if ((action !== "start" && action !== "check") || typeof orderId !== "string" || !UUID.test(orderId)) {
      return reply(400, { error: "Invalid request." });
    }

    // The service role can see every order, so check the owner ourselves.
    const db = createClient(supabaseUrl, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, {
      auth: { persistSession: false },
    });
    let order = await loadOrder(db, orderId);
    if (!order || order.userId !== user.id) return reply(404, { error: "Order not found." });
    if (order.paymentMethod !== "card") return reply(400, { error: "This order is paid on delivery." });

    // Safety net for a late or missed webhook: ask Safepay about the most
    // recent payment attempts of this order.
    const { data: attempts, error: attemptsError } = await db
      .from("payment_attempts")
      .select("tracker, status, created_at")
      .eq("orderId", orderId)
      .order("created_at", { ascending: false });
    if (attemptsError) throw attemptsError;

    let reusableTracker: string | undefined;
    for (const attempt of (attempts ?? []).slice(0, 3)) {
      if (!["created", "refunding", "refund_failed"].includes(attempt.status)) continue;
      const isLatest = attempt === attempts![0];
      const isRecent = Date.now() - Date.parse(attempt.created_at) < 50 * 60 * 1000;

      // Throttle: claim this payment for a Safepay check only if nobody
      // checked it in the last few seconds (one atomic update).
      const cutoff = new Date(Date.now() - CHECK_INTERVAL_MS).toISOString();
      const { data: claimed, error: claimError } = await db
        .from("payment_attempts")
        .update({ checkedAt: new Date().toISOString() })
        .eq("tracker", attempt.tracker)
        .or(`checkedAt.is.null,checkedAt.lt."${cutoff}"`)
        .select("tracker");
      if (claimError) throw claimError;
      if (!claimed || claimed.length === 0) {
        // Checked moments ago: answer from the database instead.
        if (isLatest && isRecent && attempt.status === "created") reusableTracker = attempt.tracker;
        continue;
      }

      try {
        const state = await settleTracker(db, attempt.tracker);
        if (state === "TRACKER_STARTED" && isLatest && isRecent) {
          reusableTracker = attempt.tracker;
        }
      } catch (e) {
        console.error("Could not check a payment", { tracker: attempt.tracker, error: describeError(e) });
      }
    }

    order = (await loadOrder(db, orderId))!;
    const expired = order.paymentExpiresAt !== null && Date.parse(order.paymentExpiresAt) <= Date.now();
    if (order.paymentStatus === "unpaid" && order.status === "pending" && expired) {
      await db.rpc("expire_unpaid_orders");
      order = (await loadOrder(db, orderId))!;
    }

    if (action === "check" || order.paymentStatus !== "unpaid") {
      return reply(200, summary(order));
    }

    // action === "start": open Safepay's payment page for this order.
    if (order.status !== "pending") {
      return reply(409, {
        ...summary(order),
        error: expired
          ? "The 30 minutes to pay for this order have run out, so it was cancelled. Please place a new order."
          : "This order can no longer be paid.",
      });
    }
    const msLeft = order.paymentExpiresAt === null ? Infinity : Date.parse(order.paymentExpiresAt) - Date.now();
    if (msLeft < MIN_TIME_TO_PAY_MS) {
      return reply(409, {
        ...summary(order),
        error: msLeft <= 0
          ? "The 30 minutes to pay for this order have run out. Please place a new order."
          : "Less than 2 minutes are left to pay for this order, which is not enough to finish safely. " +
            "Please place a new order; this one will be cancelled automatically.",
      });
    }
    if ((attempts?.length ?? 0) >= MAX_ATTEMPTS_PER_ORDER && !reusableTracker) {
      return reply(429, {
        ...summary(order),
        error: "Too many payment attempts for this order. Please place a new order or choose Cash on Delivery.",
      });
    }

    let tracker = reusableTracker;
    if (!tracker) {
      const amountCents = Math.round(Number(order.total) * 100);
      tracker = await createTracker(amountCents, order.id);
      const { error: insertError } = await db.from("payment_attempts").insert({
        tracker,
        orderId: order.id,
        amount: amountCents,
        currency: CURRENCY,
      });
      if (insertError) throw insertError;
    }

    const tbt = await createCheckoutToken();
    return reply(200, {
      ...summary(order),
      checkoutUrl: checkoutUrl(tracker, tbt, allowedReturnUrl(body?.returnUrl)),
    });
  } catch (e) {
    console.error("Payment request failed:", describeError(e));
    return reply(502, { error: "Card payments are not available right now. Please try again in a moment." });
  }
});
