import 'package:supabase_flutter/supabase_flutter.dart';
import 'profile.dart';
import 'supabase_service.dart';

class AppAuth {
  static const _networkError = 'Network error. Check your internet and try again.';

  static String? get currentUserId => AppSupabase.client.auth.currentUser?.id;

  /// Emits the user id on sign in / sign out 
  static Stream<String?> userIdChanges() => AppSupabase.client.auth.onAuthStateChange
      .map((_) => currentUserId)
      .distinct();

  static Future<UserProfile?> fetchProfile(String uid) async {
    final row = await AppSupabase.client
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    return row == null ? null : UserProfile.fromMap(row);
  }

  /// Returns null on success, or a readable error message.
  static Future<String?> signInWithEmail(String email, String password) async {
    try {
      await AppSupabase.client.auth
          .signInWithPassword(email: email.trim(), password: password);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return _networkError;
    }
  }

  static Future<String?> sendPhoneOtp(String phone) async {
    try {
      await AppSupabase.client.auth.signInWithOtp(phone: phone);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return _networkError;
    }
  }

  static Future<String?> verifyPhoneOtp(String phone, String code) async {
    try {
      await AppSupabase.client.auth
          .verifyOTP(phone: phone, token: code, type: OtpType.sms);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (_) {
      return _networkError;
    }
  }

  static Future<void> signOut() => AppSupabase.client.auth.signOut();
}