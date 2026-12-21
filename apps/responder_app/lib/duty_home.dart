import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'theme.dart';
import 'widgets.dart';

class DutyHome extends StatefulWidget {
  final UserProfile profile;
  const DutyHome({super.key, required this.profile});

  @override
  State<DutyHome> createState() => _DutyHomeState();
}

class _DutyHomeState extends State<DutyHome> with SingleTickerProviderStateMixin {
  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..forward();

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  String get _roleText => widget.profile.isLeader ? 'TEAM LEADER' : 'TEAM MEMBER';

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.panel,
        title: const Text('Sign out?'),
        content: const Text('You will stop receiving assignments on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out', style: TextStyle(color: C.red)),
          ),
        ],
      ),
    );
    if (ok == true) await AppAuth.signOut();
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: C.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: C.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: C.text)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(fontSize: 12, color: C.muted, height: 1.3)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: C.panel2,
          border: Border.all(color: C.border2),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: const TextStyle(
                fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: C.muted)),
      );

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final email = AppSupabase.client.auth.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stagger(
                parent: _enter,
                begin: 0.0,
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: C.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.add, color: C.bg, size: 22),
                    ),
                    const SizedBox(width: 10),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(kAppName,
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700, color: C.text)),
                        Text('RESPONDER',
                            style: TextStyle(fontSize: 9, letterSpacing: 1.4, color: C.muted)),
                      ],
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Sign out',
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, color: C.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Stagger(
                parent: _enter,
                begin: 0.08,
                child: Text(_roleText,
                    style: const TextStyle(fontSize: 11, letterSpacing: 1.3, color: C.muted)),
              ),
              const SizedBox(height: 4),
              Stagger(
                parent: _enter,
                begin: 0.12,
                child: const Text('Duty desk',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: C.text,
                        letterSpacing: -0.5)),
              ),
              const SizedBox(height: 6),
              Stagger(
                parent: _enter,
                begin: 0.16,
                child: const Text("Manage when you're available for new calls.",
                    style: TextStyle(fontSize: 14, color: C.muted)),
              ),
              const SizedBox(height: 18),
              Stagger(
                parent: _enter,
                begin: 0.22,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: C.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: C.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Off duty',
                                    style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: C.text)),
                                SizedBox(height: 2),
                                Text('Unavailable for dispatch',
                                    style: TextStyle(fontSize: 13, color: C.muted)),
                              ],
                            ),
                          ),
                          const Switch(value: false, onChanged: null),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'The duty switch turns on in Phase 6, when your team is linked to your account.',
                        style: TextStyle(fontSize: 12, color: C.muted, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Stagger(
                parent: _enter,
                begin: 0.3,
                child: _infoCard(
                  icon: Icons.location_on_outlined,
                  title: 'Location sharing paused',
                  subtitle: 'Starts when you go on duty.',
                  trailing: _chip('PAUSED'),
                ),
              ),
              const SizedBox(height: 12),
              Stagger(
                parent: _enter,
                begin: 0.36,
                child: _infoCard(
                  icon: Icons.assignment_outlined,
                  title: 'No incoming assignments',
                  subtitle: "You won't receive new requests while off duty.",
                ),
              ),
              const SizedBox(height: 12),
              Stagger(
                parent: _enter,
                begin: 0.44,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: C.panel,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: C.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration:
                            const BoxDecoration(color: C.primary, shape: BoxShape.circle),
                        child: Text(p.initials,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.displayName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w700, color: C.text)),
                            Text(email,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: C.muted)),
                          ],
                        ),
                      ),
                      _chip(p.roleLabel.toUpperCase()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}