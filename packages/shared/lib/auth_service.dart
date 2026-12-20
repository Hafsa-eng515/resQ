import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class AppAuth {
  /// Returns null on success, or a readable error message.
  static Future<String?> signInWithEmail(String email, String password) async {
    try {
      await AppSupabase.client.auth
          .signInWithPassword(email: email.trim(), password: password);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return 'Network error. Check your internet and try again.';
    }
  }

  static Future<void> signOut() => AppSupabase.client.auth.signOut();
}