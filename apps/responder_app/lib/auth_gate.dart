import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'duty_home.dart';
import 'sign_in_screen.dart';
import 'theme.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<String?> _ids = AppAuth.userIdChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: _ids,
      initialData: AppAuth.currentUserId,
      builder: (context, snap) {
        final uid = snap.data;
        if (uid == null) return const SignInScreen();
        return _ProfileLoader(key: ValueKey(uid), userId: uid);
      },
    );
  }
}

class _ProfileLoader extends StatefulWidget {
  final String userId;
  const _ProfileLoader({super.key, required this.userId});

  @override
  State<_ProfileLoader> createState() => _ProfileLoaderState();
}

class _ProfileLoaderState extends State<_ProfileLoader> {
  late final Future<UserProfile?> _future = AppAuth.fetchProfile(widget.userId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: C.bg,
            body: Center(child: CircularProgressIndicator(color: C.primary)),
          );
        }
        if (snap.hasError) {
          return const _Blocked(
            title: 'Could not load your account',
            message: 'Check your internet connection and sign in again.',
          );
        }
        final p = snap.data;
        if (p != null && (p.isLeader || p.isMember)) return DutyHome(profile: p);
        return const _Blocked(
          title: 'Responder accounts only',
          message:
              'This app is for team leaders and members. Citizens and dispatchers use their own apps.',
        );
      },
    );
  }
}

class _Blocked extends StatelessWidget {
  final String title;
  final String message;
  const _Blocked({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48, color: C.red),
                const SizedBox(height: 16),
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w700, color: C.text)),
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