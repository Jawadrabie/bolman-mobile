import 'package:supabase_flutter/supabase_flutter.dart';

/// Build-time settings, passed with --dart-define. Nothing is hard-coded.
abstract final class AppConfig {
  static const demoMode = bool.fromEnvironment('DEMO_MODE');
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

SupabaseClient get sb => Supabase.instance.client;

String friendlyError(Object e) {
  if (e is AuthException) return e.message;
  // Only the leading prefix: removing it anywhere would turn 'SocketException:'
  // into 'Socket' and hide the network failure from mapError.
  return e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
}
