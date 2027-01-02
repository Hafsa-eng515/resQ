import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/assign_panel.dart';
import '../widgets/common.dart';
import '../widgets/incident_map.dart';
import '../widgets/team_dialogs.dart' show teamTypeColor, teamTypeIcon;

class IncidentPage extends ConsumerWidget {
  const IncidentPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedIdProvider);
    final allAssignments = ref.watch(assignmentsProvider).value ?? const <Assignment>[];

    return EmergenciesBuilder(builder: (context, all, active) {
      Emergency? found;
      for (final x in all) {
        if (x.id == id) found = x;
      }
      final e = found;

      if (e == null) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Select an incident from the queue',
                  style: TextStyle(color: C.muted)),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.read(pageProvider.notifier).go(AppPage.queue),
                style: FilledButton.styleFrom(
                    backgroundColor: C.primary, foregroundColor: Colors.white),
                child: const Text('Back to queue'),
              ),
            ],
          ),
        );
      }

      // Offers made for this emergency, oldest first.
      final list = allAssignments.where((a) => a.emergencyId == e.id).toList()
        ..sort((a, b) => a.offeredAt.compareTo(b.offeredAt));
      final current = list.where((a) => a.isActive).lastOrNull;

      final sc = _bannerColor(e);
      final needsHelp = e.status == 'unassigned';

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FadeSlideIn(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('EMERGENCY QUEUE / ${e.code}',
                            style: const TextStyle(
                                fontSize: 11, letterSpacing: 1.2, color: C.muted)),
                        const SizedBox(height: 6),
                        Text('${typeLabel(e.type)} incident', style: heading(34)),
                        const SizedBox(height: 6),
                        const Text(
                            'Review the report, choose an available team, and track the response.',
                            style: TextStyle(color: C.muted, fontSize: 14)),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => ref.read(pageProvider.notifier).go(AppPage.queue),
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('Back to queue'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.text,
                      side: const BorderSide(color: C.border2),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 1,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: sc.withValues(alpha: 0.10),
                  border: Border.all(color: sc.withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(needsHelp ? Icons.warning_amber_rounded : Icons.info_outline,
                        color: sc),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${priorityLabel(e.priority)} · ${_headline(e, current)}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15, color: sc)),
                          const SizedBox(height: 2),
                          Text(
                              'Reported at ${clockText(e.createdAt)} · ${timeAgo(e.createdAt)}',
                              style: const TextStyle(fontSize: 13, color: C.body)),
                        ],
                      ),
                    ),
                    if (isActive(e.status)) Pill('${waitText(e.createdAt)} waiting', sc),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            IncidentMap(
              key: ValueKey('map-${e.id}-${current?.teamName}'),
              emergency: e,
              teamName: current?.teamName,
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              index: 2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      children: [
                        _reportPanel(e, ref),
                        const SizedBox(height: 16),
                        _timelinePanel(e, list, current),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: _assignPanel(e, list, current)),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  // ---------------- Headline and colour for the banner ----------------
  String _headline(Emergency e, Assignment? cur) {
    switch (e.status) {
      case 'unassigned':
        return 'Needs manual assignment';
      case 'new':
        return 'Finding the nearest team';
      case 'assigned':
        return cur == null ? 'Finding the nearest team' : 'Waiting for ${cur.teamName}';
      case 'accepted':
        return cur == null ? 'Accepted' : 'Accepted by ${cur.teamName}';
      default:
        return statusLabel(e.status);
    }
  }

  Color _bannerColor(Emergency e) {
    switch (e.status) {
      case 'unassigned':
        return C.redSoft;
      case 'new':
      case 'assigned':
        return C.amber;
      case 'resolved':
        return C.green;
      case 'cancelled':
        return C.muted;
      default:
        return C.blue;
    }
  }

  // ---------------- Citizen report ----------------
  Widget _reportPanel(Emergency e, WidgetRef ref) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Citizen report', style: heading(18)),
              const Spacer(),
              TextButton.icon(
                onPressed: () => ref.read(pageProvider.notifier).go(AppPage.live),
                icon: const Icon(Icons.map_outlined, size: 16),
                label: const Text('View on map'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: C.panel2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: C.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('DESCRIPTION',
                    style: TextStyle(fontSize: 11, letterSpacing: 1, color: C.muted)),
                const SizedBox(height: 6),
                Text(e.description ?? 'No description provided',
                    style: const TextStyle(fontSize: 14, color: C.text, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                    icon: Icons.place_outlined,
                    title: e.place,
                    sub: '${e.lat.toStringAsFixed(5)}, ${e.lng.toStringAsFixed(5)}'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoTile(
                    icon: Icons.schedule,
                    title: clockText(e.createdAt),
                    sub: 'Time received'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const _InfoTile(
              icon: Icons.photo_outlined,
              title: 'No media attached',
              sub: 'Photo and video come in Phase 10'),
        ],
      ),
    );
  }

  // ---------------- Response timeline (built from the offers) ----------------
  Widget _timelinePanel(Emergency e, List<Assignment> list, Assignment? current) {
    final events = <_Ev>[
      _Ev(e.createdAt, Icons.check, C.green, 'Report received', 'Created by citizen'),
    ];
    for (final a in list) {
      events.add(_Ev(
        a.offeredAt,
        Icons.send_outlined,
        C.blue,
        'Offered to ${a.teamName}',
        a.isManual
            ? 'Manual assignment by the dispatcher${a.note == null ? '' : ': ${a.note}'}'
            : 'Automatic: nearest ready team',
      ));
      switch (a.status) {
        case AssignmentStatus.accepted:
          events.add(_Ev(a.respondedAt ?? a.offeredAt, Icons.check, C.green,
              '${a.teamName} accepted', 'The team leader accepted the offer'));
        case AssignmentStatus.completed:
          events.add(_Ev(a.respondedAt ?? a.offeredAt, Icons.done_all, C.green,
              '${a.teamName} completed', 'Response finished'));
        case AssignmentStatus.rejected:
          events.add(_Ev(a.respondedAt ?? a.offeredAt, Icons.close, C.redSoft,
              '${a.teamName} rejected', a.rejectReason ?? 'No reason given'));
        case AssignmentStatus.expired:
          events.add(_Ev(a.expiresAt ?? a.offeredAt, Icons.timer_off_outlined, C.amber,
              '${a.teamName} did not respond', 'The offer expired'));
        case AssignmentStatus.cancelled:
          events.add(_Ev(a.respondedAt ?? a.offeredAt, Icons.block, C.muted,
              'Offer to ${a.teamName} cancelled', 'The incident was cancelled or reassigned'));
      }
    }
    events.sort((a, b) => a.time.compareTo(b.time));

    // The live "current" row at the end.
    String? nowTitle;
    String nowSub = '';
    IconData nowIcon = Icons.hourglass_top;
    Color nowColor = C.amber;
    if (e.status == 'unassigned') {
      nowTitle = 'Needs manual assignment';
      nowSub = 'No ready team found. The system keeps retrying.';
      nowIcon = Icons.warning_amber_rounded;
      nowColor = C.redSoft;
    } else if (current != null && current.isOffered) {
      nowTitle = 'Waiting for ${current.teamName}';
      nowSub = 'The leader has not answered yet';
    } else if (e.status == 'new' || (e.status == 'assigned' && current == null)) {
      nowTitle = 'Finding the nearest team';
      nowSub = 'Checking which teams are ready';
    }

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Response timeline', style: heading(18)),
          const SizedBox(height: 4),
          const Text('Updates live as teams respond',
              style: TextStyle(color: C.muted, fontSize: 12)),
          const SizedBox(height: 14),
          for (final ev in events)
            _TimelineRow(
              icon: ev.icon,
              color: ev.color,
              title: ev.title,
              sub: ev.sub,
              time: clockText(ev.time),
            ),
          if (nowTitle != null && isActive(e.status))
            _TimelineRow(
              icon: nowIcon,
              color: nowColor,
              title: nowTitle,
              sub: nowSub,
              time: 'Now',
              current: true,
            ),
        ],
      ),
    );
  }

  // ---------------- Team and offer panel ----------------
  Widget _assignPanel(Emergency e, List<Assignment> list, Assignment? current) {
    Widget body;
    if (e.status == 'cancelled') {
      body = const _NoteCard(
          icon: Icons.cancel_outlined,
          color: C.muted,
          title: 'Incident cancelled',
          text: 'The citizen cancelled this request.');
    } else if (e.status == 'resolved') {
      body = const _NoteCard(
          icon: Icons.check_circle_outline,
          color: C.green,
          title: 'Incident resolved',
          text: 'The response is complete.');
    } else if (current != null) {
      body = _OfferCard(a: current);
    } else if (e.status == 'unassigned') {
      body = _NoteCard(
          icon: Icons.warning_amber_rounded,
          color: C.redSoft,
          title: 'No team available',
          text:
              'No ready ${e.type} team was found. The system retries every 15 seconds. You can also assign a team yourself below.');
    } else {
      body = const _FindingCard();
    }

    final history = list.reversed.toList();

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Response team', style: heading(18)),
          const SizedBox(height: 4),
          Text('Automatic offer first. You can override it at any time.',
              style: const TextStyle(color: C.muted, fontSize: 12)),
          const SizedBox(height: 14),
          body,
          if (history.isNotEmpty) ...[
            const SizedBox(height: 18),
            const Text('OFFER HISTORY',
                style: TextStyle(fontSize: 11, letterSpacing: 1, color: C.muted)),
            const SizedBox(height: 8),
            for (final a in history) _HistoryRow(a: a),
          ],
          if (isActive(e.status)) ...[
            const SizedBox(height: 18),
            AssignPanel(key: ValueKey(e.id), emergency: e, current: current),
          ],
        ],
      ),
    );
  }
}

class _Ev {
  final DateTime time;
  final IconData icon;
  final Color color;
  final String title;
  final String sub;
  const _Ev(this.time, this.icon, this.color, this.title, this.sub);
}

// ---------------------------------------------------------------------------
// Offer widgets
// ---------------------------------------------------------------------------
class _OfferCard extends StatelessWidget {
  final Assignment a;
  const _OfferCard({required this.a});

  @override
  Widget build(BuildContext context) {
    final type = a.teamType ?? '';
    final color = teamTypeColor(type);
    final accepted = a.status == AssignmentStatus.accepted;
    final tone = accepted ? C.green : C.amber;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tone.withValues(alpha: 0.45), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(teamTypeIcon(type), color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.teamName,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700, color: C.text)),
                    Text(
                        (a.station == null || a.station!.trim().isEmpty)
                            ? typeLabel(type)
                            : a.station!,
                        style: const TextStyle(fontSize: 12, color: C.muted)),
                  ],
                ),
              ),
              Pill(a.isManual ? 'Manual' : 'Auto offer', tone),
            ],
          ),
          const SizedBox(height: 14),
          if (accepted)
            Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 18, color: C.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      'The leader accepted at ${clockText(a.respondedAt ?? a.offeredAt)}.',
                      style: const TextStyle(fontSize: 13, color: C.green)),
                ),
              ],
            )
          else if (a.expiresAt != null)
            _Countdown(start: a.offeredAt, end: a.expiresAt!)
          else
            const Text('Assigned by the dispatcher. The leader must acknowledge it.',
                style: TextStyle(fontSize: 13, color: C.body)),
        ],
      ),
    );
  }
}

class _Countdown extends StatefulWidget {
  final DateTime start;
  final DateTime end;
  const _Countdown({required this.start, required this.end});

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  late final Timer _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ServerClock.now();
    final totalMs = widget.end.difference(widget.start).inMilliseconds;
    final leftMs = widget.end.difference(now).inMilliseconds;
    final left = leftMs < 0 ? 0 : (leftMs / 1000).ceil();
    final progress = totalMs <= 0 ? 0.0 : (leftMs / totalMs).clamp(0.0, 1.0);
    final urgent = left <= 15;
    final color = urgent ? C.redSoft : C.amber;
    String two(int n) => n.toString().padLeft(2, '0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Icon(Icons.timer_outlined, size: 20, color: color),
            const SizedBox(width: 8),
            Text('${two(left ~/ 60)}:${two(left % 60)}', style: heading(26, color: color)),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(left == 0 ? 'time is up' : 'left to respond',
                  style: const TextStyle(fontSize: 12, color: C.muted)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            color: color,
            backgroundColor: C.border,
          ),
        ),
        const SizedBox(height: 8),
        Text(
            left == 0
                ? 'Moving to the next nearest team...'
                : 'Waiting for the team leader to accept.',
            style: const TextStyle(fontSize: 12, color: C.muted)),
      ],
    );
  }
}

class _FindingCard extends StatelessWidget {
  const _FindingCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.panel2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.border),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: C.primary),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text('Finding the nearest ready team...',
                style: TextStyle(fontSize: 13, color: C.body)),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String text;
  const _NoteCard(
      {required this.icon, required this.color, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700, color: color)),
                const SizedBox(height: 4),
                Text(text,
                    style: const TextStyle(fontSize: 12, color: C.body, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Assignment a;
  const _HistoryRow({required this.a});

  @override
  Widget build(BuildContext context) {
    final (icon, color, label) = switch (a.status) {
      AssignmentStatus.rejected => (Icons.close, C.redSoft, 'Rejected'),
      AssignmentStatus.expired => (Icons.timer_off_outlined, C.amber, 'No answer'),
      AssignmentStatus.cancelled => (Icons.block, C.muted, 'Cancelled'),
      AssignmentStatus.accepted => (Icons.check, C.green, 'Accepted'),
      AssignmentStatus.completed => (Icons.done_all, C.green, 'Completed'),
      _ => (Icons.hourglass_top, C.blue, 'Offered'),
    };
    final String? detail = switch (a.status) {
      AssignmentStatus.rejected => a.rejectReason ?? 'No reason given',
      AssignmentStatus.expired => 'Did not respond in time',
      _ => null,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.teamName,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
                if (detail != null)
                  Text(detail, style: const TextStyle(fontSize: 12, color: C.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(label,
                  style:
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
              Text(clockText(a.offeredAt),
                  style: const TextStyle(fontSize: 11, color: C.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Existing small widgets
// ---------------------------------------------------------------------------
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  const _InfoTile({required this.icon, required this.title, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.panel2,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: C.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13, color: C.text)),
                Text(sub, style: const TextStyle(fontSize: 12, color: C.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String sub;
  final String time;
  final bool current;
  const _TimelineRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.sub,
    required this.time,
    this.current = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14, color: C.text)),
                Text(sub, style: const TextStyle(fontSize: 12, color: C.muted)),
              ],
            ),
          ),
          Text(time,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: current ? FontWeight.w600 : FontWeight.w400,
                  color: current ? color : C.muted)),
        ],
      ),
    );
  }
}