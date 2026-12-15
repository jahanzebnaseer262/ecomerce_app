# T-Store

An online shop app built with **Flutter** and **Supabase**: browse products, save favourites, fill a cart,
check out with Cash on Delivery or a card, and follow your orders. It runs on Android and in the browser.

**Live demo:** https://t-store.sardarmohtasim85.workers.dev/

> Card payments run in **Safepay's sandbox (test mode)**: no real money is ever charged.
> Use the test card `4456 5300 0000 1005` (any future expiry, any CVV) for a successful payment,
> or `4456 5300 0000 1013` to see a declined one.

---

## Features

**Accounts**
- Sign up with email (6-digit verification code), log in, reset password with a code
- Sign in with Google (web and Android)
- Profile with name, username, phone and profile picture; delete account

**Shopping**
- Home with categories and promo banners; store with brands and category tabs
- Product pages with image gallery, sizes and other options, stock, ratings and reviews
- Wishlist (heart button) and cart, saved to your account across devices
- Delivery addresses with real places only: country, state/province and city are chosen from a worldwide
  list (about 172,000 cities); street and postal code are typed and checked (postal-code format per
  country, state prefixes, and in Pakistan the city's postal range); mobile numbers are checked against
  each country's numbering plan. Everything is checked again on the server before saving.

**Checkout and orders**
- Prices, shipping (Pakistan $6, free from $100; other countries $25) and stock worked out on the
  server, never in the app
- **Cash on Delivery** (Pakistan only) or **credit / debit card** (worldwide) through Safepay's secure
  hosted page
- Card orders reserve their items for 30 minutes (plus 5 minutes if payment has started);
  other shoppers see "Reserved by another shopper" instead of "Out of stock"
- Unpaid card orders are cancelled automatically and their items go back on sale
- A payment that arrives for a cancelled or already paid order is refunded automatically
- My Orders with status, payment status, Pay Now, and cancelling a pending order
- **Coupons**: percentage, fixed and free-shipping codes with minimum order, maximum discount, dates,
  usage limits and first-order-only rules; the discount is always calculated on the server; My Coupons
  lists them; at most 5 wrong codes per 10 minutes
- **Notifications**: every order change appears in Profile > Notifications and, if the customer wants,
  as an email (sent through Brevo)
- Help & Support (FAQ and contact), Terms of Use, app version

---

## Tech stack

| Part | Technology |
|---|---|
| App | Flutter 3.38, Dart, GetX (state, navigation), GetStorage |
| Backend | Supabase: Postgres with Row Level Security, Auth, Storage, Edge Functions (Deno), pg_cron |
| Payments | Safepay (Pakistan) hosted checkout, signed webhooks |
| Addresses | countries-states-cities-database (ODbL), Google libaddressinput postal formats, GeoNames postal codes, libphonenumber |
| Emails | Supabase Auth through Brevo SMTP |
| Web hosting | Cloudflare (static files with security headers) |

## How it is built

```
Screens (Flutter)  ->  GetX controllers  ->  Repositories  ->  Supabase
                                                               |-- Postgres tables + Row Level Security
                                                               |-- SQL functions: place_order, cancel_order, ...
                                                               |-- Edge Functions: payments, safepay-webhook  <->  Safepay
                                                               '-- Storage: product images, profile pictures
```

- `lib/features/...` screens and controllers per feature (authentication, shop, personalization)
- `lib/data/repositries/...` all database and server calls
- `supabase/setup.sql` the whole database: tables, security rules, functions (run once, safe to run again)
- `supabase/seed_products.sql` demo catalogue
- `supabase/functions/` server code: card payments (`payments`, `safepay-webhook`) and verified
  addresses (`addresses`)

## Security

- **Row Level Security** on every table: users only ever see and change their own rows
- Orders are created only by the `place_order` database function, which takes prices from the products table
- Card details are typed only on Safepay's page; the app and database never see them
- The Safepay secret key and webhook secret live only in Supabase's secret settings
- An order is marked paid only by the server, after a webhook with a valid HMAC-SHA512 signature
  **and** a direct status check with Safepay
- At most 2 unpaid card orders per customer, so nobody can block the stock
- The web version sends security headers (no framing, no MIME sniffing, HTTPS only)

---

## Run your own copy

You need Flutter 3.38+, a free [Supabase](https://supabase.com) project, and (for card payments)
a free [Safepay sandbox account](https://sandbox.api.getsafepay.com/dashboard/register).

### 1. Database
1. Supabase Dashboard -> **SQL Editor** -> paste the whole `supabase/setup.sql` -> **Run**.
2. Optional demo products: run `supabase/seed_products.sql`, then upload the product pictures to the
   `product-images` storage bucket.
3. Put your project URL and anon key in `lib/utils/constants/supabase_config.dart`
   (Project Settings -> API). Never put the service_role key in the app.

### 2. Login emails
- **Authentication -> Emails**: in the "Confirm signup" and "Reset password" templates use `{{ .Token }}`,
  because the app asks for the 6-digit code.
- For reliable delivery set up custom SMTP (for example Brevo) under **Authentication -> Emails -> SMTP**.

### 3. Card payments (Safepay)
1. **Edge Functions -> Secrets** in Supabase:

   | Name | Value |
   |---|---|
   | `SAFEPAY_ENV` | `sandbox` (or `production` for real money) |
   | `SAFEPAY_PUBLIC_KEY` | Safepay: Developers -> API -> Public API Key |
   | `SAFEPAY_SECRET_KEY` | Safepay: Developers -> API -> Secret Key |
   | `SAFEPAY_WEBHOOK_SECRET` | Safepay: Developers -> Endpoints -> shared secret |
   | `APP_RETURN_ORIGINS` | your app's web addresses, comma separated, e.g. `http://localhost:8093,https://your-site` |

2. Deploy the two functions (log in once with `npx supabase login`):
   ```bash
   npx supabase functions deploy payments --remote=<project-ref> --use-api
   npx supabase functions deploy safepay-webhook --remote=<project-ref> --use-api --no-verify-jwt
   npx supabase functions deploy payment-return --remote=<project-ref> --use-api --no-verify-jwt
   ```
3. Safepay: **Developers -> Endpoints -> Add an endpoint**
   `https://<project-ref>.supabase.co/functions/v1/safepay-webhook`, subscribed to
   `payment.succeeded`, `payment.failed` and `payment.refunded`.

### 4. Addresses (countries, states, cities)
1. After `setup.sql`, run `supabase/data/address_data.sql` in the SQL Editor (countries, states/provinces,
   Pakistani postal codes).
2. Table Editor -> `geo_cities` -> **Insert -> Import data from CSV** -> `supabase/data/geo_cities.csv`
   (about 172,000 cities).
3. Deploy: `npx supabase functions deploy addresses --remote=<project-ref> --use-api`
4. To rebuild the data from the sources: `python supabase/data/build_geo_data.py <download folder>`
   (see the script for the download links).

### 5. Google sign-in
1. Google Cloud: create a project, the OAuth consent screen, and two OAuth clients:
   - **Web application** with your site and `http://localhost:8093` as JavaScript origins and
     `https://<project-ref>.supabase.co/auth/v1/callback` as redirect URI
   - **Android** with package `com.jahanzeb.tstore` and your signing key's SHA-1
2. Supabase **Authentication -> Sign In / Providers -> Google**: enable, add the web client ID and secret.
3. Supabase **Authentication -> URL Configuration**: your site as Site URL, plus `https://your-site/**`
   and `http://localhost:8093/**` as redirect URLs.
4. Put the web client ID (public) in `supabase_config.dart` -> `googleWebClientId`.

### 6. Order emails (optional)
1. Brevo: **SMTP & API -> API Keys** -> create a key. Supabase **Edge Functions -> Secrets**: add
   `BREVO_API_KEY`, `NOTIFY_SENDER_EMAIL` (a sender verified in Brevo) and `NOTIFY_SITE_URL` (your site).
2. SQL Editor: `select decrypted_secret from vault.decrypted_secrets where name = 'notify_secret';`
   and add that value as the secret `NOTIFY_SECRET`.
3. Deploy: `npx supabase functions deploy notify --remote=<project-ref> --use-api --no-verify-jwt`
4. Coupons are managed in the Table Editor (`coupons` table).

### 7. Run and build
```bash
flutter pub get
flutter run -d chrome                                   # try it in the browser
flutter build web --release --no-tree-shake-icons --pwa-strategy=none   # web version in build/web (no offline cache, so visitors always get the latest version)
flutter build apk --release --no-tree-shake-icons       # Android APK
```
To host the web version, upload the `build/web` folder to any static host (this project uses Cloudflare;
`web/_headers` adds the security headers there). Set `webAppUrl` in `supabase_config.dart` to its address,
so phones are sent back to the app after paying.

---

## Authors

Built by [@jahanzebnaseer262](https://github.com/jahanzebnaseer262) and [@mohtasimijaz](https://github.com/mohtasimijaz).
