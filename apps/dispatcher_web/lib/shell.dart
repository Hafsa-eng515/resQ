import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'pages/coming_soon_page.dart';
import 'pages/incident_page.dart';
import 'pages/live_page.dart';
import 'pages/queue_page.dart';
import 'providers.dart';
import 'theme.dart';
import 'widgets/common.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  Widget _body(AppPage p) {
    switch (p) {
      case AppPage.live:
        return const LivePage();
      case AppPage.queue:
        return const QueuePage();
      case AppPage.incident:
        return const IncidentPage();
      case AppPage.teams:
        return const ComingSoonPage(
          icon: Icons.groups_outlined,
          title: 'Teams & responders',
          phase: 'Phase 6',
          note: 'Teams, leaders and members, availability and the assign-team flow.',
        );
      case AppPage.reports:
        return const ComingSoonPage(
          icon: Icons.bar_chart_rounded,
          title: 'Reports & history',
          phase: 'Phase 12',
          note: 'Resolved cases, response times and exports.',
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(pageProvider);
    return Scaffold(
      backgroundColor: C.bg,
      body: Row(
        children: [
          const _Sidebar(),
          Expanded(
            child: Column(
              children: [
                _TopBar(page: page),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: const Offset(0, 0.02), end: Offset.zero)
                            .animate(anim),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(key: ValueKey(page), child: _body(page)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(pageProvider);
    final attention = ref.watch(emergenciesProvider).maybeWhen(
          data: (all) =>
              all.where((e) => isActive(e.status) && needsAttention(e.status)).length,
          orElse: () => 0,
        );
    void go(AppPage p) => ref.read(pageProvider.notifier).go(p);
    final profile = ref.watch(profileProvider).value;
    final email = AppSupabase.client.auth.currentUser?.email ?? '';

    return Container(
      width: 244,
      padding: const EdgeInsets.all(16),
      color: C.side,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFD5EBDC),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.add, color: C.primary, size: 24),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kAppName, style: heading(20, color: C.sideText)),
                  const Text('DISPATCH',
                      style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: C.sideMuted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 10),
            child: Text('WORKSPACE',
                style: TextStyle(fontSize: 11, letterSpacing: 1.2, color: C.sideMuted)),
          ),
          _NavItem(
              icon: Icons.map_outlined,
              label: 'Live operations',
              selected: page == AppPage.live,
              onTap: () => go(AppPage.live)),
          _NavItem(
              icon: Icons.list_alt_outlined,
              label: 'Emergency queue',
              badge: attention,
              selected: page == AppPage.queue || page == AppPage.incident,
              onTap: () => go(AppPage.queue)),
          _NavItem(
              icon: Icons.groups_outlined,
              label: 'Teams & responders',
              selected: page == AppPage.teams,
              onTap: () => go(AppPage.teams)),
          _NavItem(
              icon: Icons.bar_chart_rounded,
              label: 'Reports & history',
              selected: page == AppPage.reports,
              onTap: () => go(AppPage.reports)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0x14FFFFFF),
              border: Border.all(color: const Color(0x1FFFFFFF)),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.circle, size: 8, color: Color(0xFF7BE0A4)),
                  SizedBox(width: 8),
                  Text('ON SHIFT',
                      style: TextStyle(
                          fontSize: 11, letterSpacing: 1, color: Color(0xFF7BE0A4))),
                ]),
                SizedBox(height: 6),
                Text('Control room',
                    style: TextStyle(fontWeight: FontWeight.w600, color: C.sideText)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: C.sideActive, shape: BoxShape.circle),
                child: Text(profile?.initials ?? 'D',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 12, color: C.sideText)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile?.displayName ?? 'Dispatcher',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13, color: C.sideText)),
                    Text(email,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: C.sideMuted)),
                  ],
                ),
              ),
              Tooltip(
                message: 'Sign out',
                child: IconButton(
                  onPressed: () => AppAuth.signOut(),
                  icon: const Icon(Icons.logout, size: 18, color: C.sideMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _h = false;

  @override
  Widget build(BuildContext context) {
    final sel = widget.selected;
    final fg = (sel || _h) ? C.sideText : C.sideMuted;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _h = true),
      onExit: (_) => setState(() => _h = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: sel ? C.sideActive : (_h ? const Color(0x1AFFFFFF) : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 20, color: fg),
              const SizedBox(width: 12),
              Expanded(
                child: Text(widget.label,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                        color: fg)),
              ),
              if (widget.badge > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: C.red,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('${widget.badge}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- Top bar ----------------
class _TopBar extends ConsumerWidget {
  final AppPage page;
  const _TopBar({required this.page});

  String get _title {
    switch (page) {
      case AppPage.live:
        return 'Live operations';
      case AppPage.queue:
        return 'Emergency queue';
      case AppPage.incident:
        return 'Incident details';
      case AppPage.teams:
        return 'Teams & responders';
      case AppPage.reports:
        return 'Reports & history';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attention = ref.watch(emergenciesProvider).maybeWhen(
          data: (all) =>
              all.where((e) => isActive(e.status) && needsAttention(e.status)).length,
          orElse: () => 0,
        );
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: const BoxDecoration(
        color: C.panel,
        border: Border(bottom: BorderSide(color: C.border)),
      ),
      child: Row(
        children: [
          const Text('Dispatcher', style: TextStyle(color: C.muted, fontSize: 13)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.chevron_right, size: 16, color: C.muted),
          ),
          Text(_title,
              style: const TextStyle(
                  color: C.text, fontSize: 13, fontWeight: FontWeight.w600)),
          const Spacer(),
          const _ConnectedPill(),
          const SizedBox(width: 18),
          const _LiveClock(),
          const SizedBox(width: 14),
          Tooltip(
            message: 'Incidents needing attention',
            child: Badge(
              isLabelVisible: attention > 0,
              label: Text('$attention'),
              backgroundColor: C.red,
              textColor: Colors.white,
              child: const Icon(Icons.notifications_none, color: C.body),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectedPill extends ConsumerWidget {
  const _ConnectedPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(emergenciesProvider);
    final (String, Color) st = async.when(
      data: (_) => ('Connected', C.green),
      loading: () => ('Connecting', C.amber),
      error: (_, _) => ('Offline', C.red),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: st.$2.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseRing(
            color: st.$2,
            size: 8,
            child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: st.$2, shape: BoxShape.circle)),
          ),
          const SizedBox(width: 10),
          Text(st.$1,
              style: TextStyle(color: st.$2, fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }
}

class _LiveClock extends StatefulWidget {
  const _LiveClock();

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<_LiveClock> {
  late final Timer _t;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.schedule, size: 16, color: C.muted),
        const SizedBox(width: 6),
        Text(clockText(_now), style: const TextStyle(color: C.body, fontSize: 13)),
      ],
    );
  }
}