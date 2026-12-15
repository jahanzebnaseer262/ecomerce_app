// Safepay sends the customer here after paying or cancelling (with a form
// POST, sometimes a normal link). Answers every return with "303 See Other":
//
// - Payment started in the phone app (app=1): straight back into the T-Store
//   app, with an Android link that names the app's exact ID (no other app can
//   receive it). If the app cannot be opened, Chrome shows the shop's
//   "Payment finished" page instead (browser_fallback_url).
// - Payment started on the website: the shop's payment_complete page.
//
// Public on purpose (Safepay's return carries no login): it reads nothing,
// stores nothing, ignores what Safepay sends, and only forwards to the T-Store
// app or to pages on the APP_RETURN_ORIGINS list. The app always asks the
// server whether the payment went through, so this link cannot mark anything
// as paid.

import { allowedReturnUrl } from "../_shared/return_url.ts";

const APP_PACKAGE = "com.jahanzeb.tstore";

Deno.serve((req) => {
  if (req.method !== "GET" && req.method !== "POST" && req.method !== "HEAD") {
    return new Response("Method not allowed", { status: 405, headers: { Allow: "GET, POST, HEAD" } });
  }
  const params = new URL(req.url).searchParams;
  const to = allowedReturnUrl(params.get("to"));
  if (!to) {
    return new Response("This return address is not allowed.", {
      status: 400,
      headers: { "Content-Type": "text/plain; charset=utf-8" },
    });
  }
  const fromApp = params.get("app") === "1";

  // Rebuild the page address ourselves: our own page, only our own marker
  // (Safepay may have added its details to the end of the address).
  const page = new URL(to);
  page.search = fromApp ? "?app=1" : "";
  page.hash = "";

  const location = fromApp
    ? `intent://payment-complete#Intent;scheme=tstore;package=${APP_PACKAGE};` +
      `S.browser_fallback_url=${encodeURIComponent(page.toString())};end`
    : page.toString();

  return new Response(null, {
    status: 303,
    headers: { Location: location, "Cache-Control": "no-store", "Referrer-Policy": "no-referrer" },
  });
});
