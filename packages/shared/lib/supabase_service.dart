import 'package:supabase_flutter/supabase_flutter.dart';
import 'constants.dart';

class AppSupabase {
  static Future<void> init() async {
     if (supabaseUrl.isEmpty || supabaseKey.isEmpty) {
    throw StateError('Missing keys. Run with --dart-define-from-file=../../env.json');
  }
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  }

  static SupabaseClient get client => Supabase.instance.client;
}