import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'pages/sign_in_page.dart';
import 'shell.dart';
import 'theme.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(currentUserIdProvider);
    if (uid == null) return const SignInPage();

    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const _Splash(),
      error: (e, _) => _Blocked(
        title: 'Could not load your account',
        message: 'Check your internet and sign in again.\n$e',
      ),
      data: (p) {
        if (p != null && p.isDispatcher) return const AppShell();
        return const _Blocked(
          title: 'Access denied',
          message: 'This account is not a dispatcher. Sign in with a dispatcher account.',
        );
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: C.bg,
        body: Center(child: CircularProgressIndicator(color: C.primary)),
      );
}

class _Blocked extends StatelessWidget {
  final String title;
  final String message;
  const _Blocked({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48, color: C.redSoft),
                const SizedBox(height: 16),
                Text(title, style: heading(24)),
                const SizedBox(height: 8),
                Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: C.muted, height: 1.4)),
                const SizedBox(height: 22),
                ElevatedButton(
                  onPressed: () => AppAuth.signOut(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: C.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}