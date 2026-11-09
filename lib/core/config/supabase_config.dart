
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/secure_auth_storage.dart';

class SupabaseConfig {
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static final ValueNotifier<int> authStateListenable = ValueNotifier<int>(0);

  static Future<void> initialize() async {
    String url = const String.fromEnvironment('SUPABASE_URL');
    String key = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

    if (url.isEmpty || key.isEmpty) {
      if (!dotenv.isInitialized) {
        try {
          await dotenv.load(fileName: '.env');
        } catch (_) {}
      }
      url = url.isNotEmpty ? url : (dotenv.env['SUPABASE_URL'] ?? '');
      key = key.isNotEmpty ? key : (dotenv.env['SUPABASE_PUBLISHABLE_KEY'] ?? '');
    }

    if (url.isEmpty || key.isEmpty) {
      throw StateError(
        'SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY must be provided via '
        '--dart-define-from-file=.env or environment variables.',
      );
    }

    await Supabase.initialize(
      url: url,
      publishableKey: key,
      authOptions: FlutterAuthClientOptions(
        localStorage: SecureAuthStorage.instance,
      ),
    );
    _initialized = true;

    client.auth.onAuthStateChange.listen((_) {
      authStateListenable.value++;
    });
  }

  static SupabaseClient get client {
    return Supabase.instance.client;
  }

  static bool get hasActiveSession {
    if (!_initialized) return false;
    final session = client.auth.currentSession;
    if (session == null) return false;
    if (session.isExpired && !SecureAuthStorage.instance.rememberMe) {
      return false;
    }
    return true;
  }
}


