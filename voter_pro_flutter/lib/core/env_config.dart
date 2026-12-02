import 'package:flutter/services.dart' show rootBundle;

/// Loads public client configuration from bundled `.env` with compile-time
/// `--dart-define` overrides and safe fallback defaults.
class EnvConfig {
  static const String _defaultSupabaseUrl =
      'https://wqmemdlmamqojtmzcoja.supabase.co';
  static const String _defaultSupabaseAnonKey =
      'sb_publishable_-3dgfbqhjiy1kG1w-RJn8g_7Ki9AXwK';

  static final Map<String, String> _values = {};

  static Future<void> load() async {
    _values.clear();
    try {
      final raw = await rootBundle.loadString('.env');
      for (final rawLine in raw.split('\n')) {
        final line = rawLine.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        final eqIndex = line.indexOf('=');
        if (eqIndex <= 0) continue;
        final key = line.substring(0, eqIndex).trim();
        var value = line.substring(eqIndex + 1).trim();
        if (value.length >= 2 &&
            ((value.startsWith('"') && value.endsWith('"')) ||
                (value.startsWith("'") && value.endsWith("'")))) {
          value = value.substring(1, value.length - 1);
        }
        _values[key] = value;
      }
    } catch (_) {
      // Fallback to dart-define or defaults if .env asset is unavailable.
    }
  }

  static String get supabaseUrl {
    const defined = String.fromEnvironment('VITE_SUPABASE_URL');
    if (defined.isNotEmpty) return defined;
    final fromFile = _values['VITE_SUPABASE_URL'];
    if (fromFile != null && fromFile.isNotEmpty) return fromFile;
    return _defaultSupabaseUrl;
  }

  static String get supabaseAnonKey {
    const defined = String.fromEnvironment('VITE_SUPABASE_ANON_KEY');
    if (defined.isNotEmpty) return defined;
    final fromFile = _values['VITE_SUPABASE_ANON_KEY'];
    if (fromFile != null && fromFile.isNotEmpty) return fromFile;
    return _defaultSupabaseAnonKey;
  }

  static String get clerkPublishableKey {
    const defined = String.fromEnvironment('VITE_CLERK_PUBLISHABLE_KEY');
    if (defined.isNotEmpty) return defined;
    return _values['VITE_CLERK_PUBLISHABLE_KEY'] ?? '';
  }
}

