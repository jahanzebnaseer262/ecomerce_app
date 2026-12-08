/// Connection details for the app's Supabase project.
///
/// Both values come from the Supabase dashboard -> Project Settings -> API.
/// The anon (public) key is designed to be shipped inside apps: what it can
/// do is limited by the Row Level Security rules in supabase/setup.sql.
/// NEVER put the service_role / secret key here.
class SupabaseConfig {
  SupabaseConfig._();

  static const String url = 'https://ktsuuajlwuuxgohckncq.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imt0c3V1YWpsd3V1eGdvaGNrbmNxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY3MDM0NTIsImV4cCI6MjExMjI3OTQ1Mn0.rbAcent7yx5Pb1e4eWhMm-R4LOtb6EPOHQMmcjZmMj0';
}
