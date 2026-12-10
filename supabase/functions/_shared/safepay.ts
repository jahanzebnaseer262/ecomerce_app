// Talking to Safepay's API. Runs only on the server (Supabase Edge Functions),
// because it uses the Safepay secret key, which must never be in the app.
//
// Secrets (Supabase Dashboard -> Edge Functions -> Secrets):
//   SAFEPAY_PUBLIC_KEY      Public API Key   (Safepay: Developers -> API)
//   SAFEPAY_SECRET_KEY      API Secret Key   (Safepay: Developers -> API)
//   SAFEPAY_WEBHOOK_SECRET  Shared secret    (Safepay: Developers -> Endpoints)
//   SAFEPAY_ENV             "sandbox" (test money) or "production" (real money)

const ENVIRONMENT = Deno.env.get("SAFEPAY_ENV") === "production" ? "production" : "sandbox";

const API_BASE = ENVIRONMENT === "production"
  ? "https://api.getsafepay.com"
  : "https://sandbox.api.getsafepay.com";

const CHECKOUT_BASE = ENVIRONMENT === "production"
  ? "https://getsafepay.com/embedded/"
  : "https://sandbox.api.getsafepay.com/embedded/";

/** The currency the shop charges in. Amounts are sent in cents. */
export const CURRENCY = "USD";

/** A readable message for the logs (database errors are plain objects). */
export function describeError(e: unknown): string {
  if (e instanceof Error) return e.message;
  if (e && typeof e === "object") {
    const { message, code, details, hint } = e as Record<string, unknown>;
    return [code, message, details, hint].filter(Boolean).join(" | ") || JSON.stringify(e);
  }
  return String(e);
}

export class SafepayError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

function secret(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`Missing secret ${name}`);
  return value;
}

// deno-lint-ignore no-explicit-any
async function call(path: string, method: "GET" | "POST", body?: unknown): Promise<any> {
  const res = await fetch(API_BASE + path, {
    method,
    headers: {
      "x-sfpy-merchant-secret": secret("SAFEPAY_SECRET_KEY"),
      "Content-Type": "application/json",
      "Accept": "application/json",
    },
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(15000),
  });
  const text = await res.text();
  // deno-lint-ignore no-explicit-any
  let json: any = null;
  try {
    json = JSON.parse(text);
  } catch {
    // not JSON
  }
  if (!res.ok) {
    const message = json?.status?.message ??
      (Array.isArray(json?.status?.errors) ? json.status.errors.join(", ") : text.slice(0, 200));
    throw new SafepayError(res.status, `Safepay ${method} ${path.split("/").slice(0, 4).join("/")}: ${res.status} ${message}`);
  }
  return json;
}

/** Start a payment ("tracker") for an amount in cents. Returns its token. */
export async function createTracker(amountCents: number, orderId: string): Promise<string> {
  const json = await call("/order/payments/v3/", "POST", {
    merchant_api_key: secret("SAFEPAY_PUBLIC_KEY"),
    intent: "CYBERSOURCE",
    mode: "payment",
    entry_mode: "raw",
    currency: CURRENCY,
    amount: amountCents,
    metadata: { source: "hosted", order_id: orderId },
  });
  const token = json?.data?.tracker?.token;
  if (typeof token !== "string" || !token) throw new SafepayError(502, "Safepay did not return a tracker");
  return token;
}

/** A short-lived token (about 1 hour) that lets the customer open the payment page. */
export async function createCheckoutToken(): Promise<string> {
  const json = await call("/client/passport/v1/token", "POST");
  const token = json?.data;
  if (typeof token !== "string" || !token) throw new SafepayError(502, "Safepay did not return a checkout token");
  return token;
}

/** Address of Safepay's hosted payment page for a tracker. */
export function checkoutUrl(tracker: string, tbt: string, returnUrl?: string): string {
  const params: Record<string, string | undefined> = {
    environment: ENVIRONMENT,
    tracker,
    tbt,
    source: "hosted",
    redirect_url: returnUrl,
    cancel_url: returnUrl,
  };
  const query = Object.entries(params)
    .filter(([, v]) => v !== undefined)
    .map(([k, v]) => `${encodeURIComponent(k)}=${encodeURIComponent(v!)}`)
    .join("&");
  return `${CHECKOUT_BASE}?${query}`;
}

export interface TrackerInfo {
  /** e.g. TRACKER_STARTED, TRACKER_ENDED (paid), TRACKER_REFUNDED */
  state: string;
  amount: number | null;
  currency: string | null;
}

/** Ask Safepay directly what happened to a payment. */
export async function fetchTracker(tracker: string): Promise<TrackerInfo> {
  const json = await call(`/reporter/api/v1/payments/${encodeURIComponent(tracker)}`, "GET");
  const t = json?.data?.tracker ?? json?.data ?? {};
  const quote = t?.purchase_totals?.quote_amount;
  return {
    state: String(t?.state ?? ""),
    amount: typeof quote?.amount === "number" ? quote.amount : null,
    currency: typeof quote?.currency === "string" ? quote.currency : null,
  };
}

/** Give a payment back to the customer. Tries a refund, then a void. */
export async function refundPayment(tracker: string, amountCents: number): Promise<void> {
  const path = `/order/payments/v3/${encodeURIComponent(tracker)}`;
  try {
    await call(`${path}/refund`, "POST", { currency: CURRENCY, amount: amountCents });
    return;
  } catch (refundError) {
    // Very recent payments sometimes have to be voided instead of refunded.
    for (const kind of ["VOID_CAPTURE", "VOID_PAYMENT"]) {
      try {
        await call(`${path}/void`, "POST", { kind });
        return;
      } catch {
        // try the next way
      }
    }
    throw refundError;
  }
}

function toHex(buffer: ArrayBuffer): string {
  return [...new Uint8Array(buffer)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function sameText(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

/**
 * Check that a webhook really comes from Safepay: its X-SFPY-SIGNATURE header
 * must be the HMAC-SHA512 of the message made with our webhook secret.
 */
export async function verifyWebhookSignature(rawBody: string, signature: string | null): Promise<boolean> {
  if (!signature) return false;
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret("SAFEPAY_WEBHOOK_SECRET")),
    { name: "HMAC", hash: "SHA-512" },
    false,
    ["sign"],
  );
  // Safepay's documentation is not clear about the exact text that is
  // signed, so accept the raw body or its JSON form. All of them need the secret.
  const candidates = [rawBody];
  try {
    const parsed = JSON.parse(rawBody);
    candidates.push(JSON.stringify(parsed));
    if (parsed?.data !== undefined) candidates.push(JSON.stringify(parsed.data));
  } catch {
    // not JSON: only the raw body can match
  }
  const given = signature.trim().toLowerCase();
  for (const text of candidates) {
    const mac = toHex(await crypto.subtle.sign("HMAC", key, encoder.encode(text)));
    if (sameText(mac, given)) return true;
  }
  return false;
}
