/// Runtime configuration.
///
/// Leave the Supabase values empty to run fully offline on the local SQLite
/// database. To switch to Supabase later, run with:
///
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=your-anon-key
///
/// and apply supabase/migrations (in order) to that project.
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get useSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
