// Where customers may be sent after paying at Safepay.

/** Only the app's own addresses (listed in the APP_RETURN_ORIGINS secret). */
export function allowedReturnUrl(value: unknown): string | undefined {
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

/**
 * The address given to Safepay. Safepay returns the customer with a form
 * POST, which a static website refuses, so the customer first goes to the
 * payment-return function (see supabase/functions/payment-return).
 *
 * Payments started in the phone app (their page address has app=1) get a
 * separate app=1 first in this address: Safepay may add its own details to
 * the end of the address, and must not be able to damage that marker.
 */
export function relayedReturnUrl(supabaseUrl: string, returnUrl: string): string {
  const fromApp = new URL(returnUrl).searchParams.get("app") === "1";
  return `${supabaseUrl}/functions/v1/payment-return?${fromApp ? "app=1&" : ""}to=${encodeURIComponent(returnUrl)}`;
}
