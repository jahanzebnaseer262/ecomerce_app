/// Connection details for the app's Supabase project.
///
/// Both values come from the Supabase dashboard -> Project Settings -> API.
/// The anon (public) key is designed to be shipped inside apps: what it can
/// do is limited by the Row Level Security rules in supabase/setup.sql.
/// NEVER put the service_role / secret key here.
class SupabaseConfig {
  SupabaseConfig._();

  /// Google sign-in: the "Web application" OAuth client ID from Google Cloud
  /// (APIs & Services -> Credentials). It is public, not a secret. The
  /// client secret goes only into Supabase (Authentication -> Google).
  static const String googleWebClientId =
      '44505917612-7iofktfibjp9i4dn0dbljtv7bnk1mnth.apps.googleusercontent.com';

  /// Address of the hosted web version (no slash at the end). Phones are
  /// sent to its payment_complete.html page after paying, which offers a
  /// "Return to T-Store" button that opens the app again.
  static const String webAppUrl = 'https://t-store.sardarmohtasim85.workers.dev';

  /// Cloudflare Turnstile (bot protection on sign-up, login and code
  /// emails): the widget's public "Site Key". Its secret key goes only into
  /// Supabase (Authentication -> Attack Protection). Empty = no check.
  /// Local test builds can pass --dart-define=TURNSTILE_SITE_KEY= (empty) to
  /// skip the check; this only works while CAPTCHA is switched off in Supabase.
  static const String turnstileSiteKey =
      String.fromEnvironment('TURNSTILE_SITE_KEY', defaultValue: '0x4AAAAAAGqjtUmKQTjN7Eq9');

  static const String url = 'https://ktsuuajlwuuxgohckncq.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imt0c3V1YWpsd3V1eGdvaGNrbmNxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY3MDM0NTIsImV4cCI6MjExMjI3OTQ1Mn0.rbAcent7yx5Pb1e4eWhMm-R4LOtb6EPOHQMmcjZmMj0';
}
