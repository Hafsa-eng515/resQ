import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../profile.dart';
import '../supabase_service.dart';

/// Fires on sign in, sign out, token refresh.
final authStateProvider = StreamProvider<AuthState>(
  (ref) => AppSupabase.client.auth.onAuthStateChange,
);

final currentUserIdProvider = Provider<String?>((ref) {
  ref.watch(authStateProvider);
  return AppSupabase.client.auth.currentUser?.id;
});

final profileProvider = FutureProvider<UserProfile?>((ref) async {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return null;
  final row = await AppSupabase.client
      .from('profiles')
      .select()
      .eq('id', uid)
      .maybeSingle();
  return row == null ? null : UserProfile.fromMap(row);
});