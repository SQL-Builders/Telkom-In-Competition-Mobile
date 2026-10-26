import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static String get supabaseUrl => dotenv.env['SUPABASE_URL']!;

  static String get publishableKey => dotenv.env['SUPABASE_PUBLISHABLE_KEY']!;

  static Future<void> initialize() async {
    await Supabase.initialize(url: supabaseUrl, publishableKey: publishableKey);
  }

  static SupabaseClient get client => Supabase.instance.client;
}
