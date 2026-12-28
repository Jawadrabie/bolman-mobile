import 'package:supabase_flutter/supabase_flutter.dart';

/// Build-time settings, passed with --dart-define. Nothing is hard-coded.
abstract final class AppConfig {
  static const demoMode = bool.fromEnvironment('DEMO_MODE');

  /// Needs the `parse-trip-search` edge function to be deployed.
  static const aiSearch = bool.fromEnvironment('AI_SEARCH');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

SupabaseClient get sb => Supabase.instance.client;
