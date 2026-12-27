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

  DutyInfo? _duty;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  int _request = 0; 
  late final void Function() _stopWatching;

  String get _uid => widget.profile.id;

  @override
  void initState() {
    super.initState();
    _load();
    _stopWatching = DutyService.watch(_uid, _load);
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final info = await DutyService.fetch(_uid);
      if (!mounted || request != _request) return;
      setState(() {
        _duty = info;
        _loading = false;
        _error = info == null ? 'Your account is not linked to a team. Ask the dispatcher.' : null;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your duty status. Check your internet.';
      });
    }
  }

  Future<void> _setDuty(bool onDuty) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    String? failure;
    try {
      await DutyService.setOnDuty(_uid, onDuty);
    } catch (_) {
      failure = 'Could not change duty status. Try again.';
    }
    await _load();
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = failure ?? _error;
    });
  }

  @override
  void dispose() {
    _stopWatching();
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
        content: const Text('You will be marked off duty and stop receiving assignments.'),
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
    if (ok != true) return;
    // Do not leave a signed-out responder "on duty": the server would still send offers.
    if (_duty?.isOnDuty ?? false) {
      try {
        await DutyService.setOnDuty(_uid, false);
      } catch (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not go off duty. Check your internet and try again.')));
        return;
      }
    }
    await AppAuth.signOut();
  }

  Widget _dutyCard() {
    final d = _duty;
    final on = d?.isOnDuty ?? false;
    final busy = d?.isBusy ?? false;
    final active = on || busy;
    final title = _loading
        ? 'Checking...'
        : d == null
            ? 'Unavailable'
            : busy
                ? 'On assignment'
                : on
                    ? 'On duty'
                    : 'Off duty';
    final subtitle = d == null
        ? 'Duty status not available'
        : busy
            ? 'The system frees you when the job ends'
            : on
                ? 'Available for dispatch'
                : 'Unavailable for dispatch';
    final fg = active ? Colors.white : C.text;
    final sub = active ? Colors.white70 : C.muted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: active ? C.primary : C.primarySoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: active ? C.primary : C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Column(
                    key: ValueKey(title),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: fg)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 13, color: sub)),
                    ],
                  ),
                ),
              ),
              if (_loading || _saving)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: fg),
                  ),
                ),
              Switch(
                value: active,
                activeTrackColor: C.green,
                onChanged: (d == null || busy || _saving) ? null : _setDuty,
              ),
            ],
          ),
          if (d != null) ...[
            const SizedBox(height: 10),
            Text(
              d.isLeader
                  ? '${d.teamName}. Offers need you and at least one member on duty.'
                  : '${d.teamName}. Your team needs its leader on duty too.',
              style: TextStyle(fontSize: 12, color: sub, height: 1.3),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: C.panel,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_error!, style: const TextStyle(fontSize: 12, color: C.red)),
                  ),
                  TextButton(
                    onPressed: _saving ? null : _load,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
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
                child: _dutyCard(),
              ),
              const SizedBox(height: 14),
              Stagger(
                parent: _enter,
                begin: 0.3,
                child: _infoCard(
                  icon: Icons.location_on_outlined,
                  title: 'Location sharing not active',
                  subtitle: 'Live location comes in a later update.',
                  trailing: _chip('OFF'),
                ),
              ),
              const SizedBox(height: 12),
              Stagger(
                parent: _enter,
                begin: 0.36,
                child: _infoCard(
                  icon: Icons.assignment_outlined,
                  title: 'No incoming assignments',
                  subtitle: 'The offer screen comes in a later update.',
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