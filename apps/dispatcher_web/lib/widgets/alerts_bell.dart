import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'package:web/web.dart' as web;
import '../providers.dart';
import '../services/alert_sound.dart';
import '../theme.dart';

class _Alert {
  final String key;
  final String emergencyId;
  final String title;
  final String sub;
  final DateTime time;
  final IconData icon;
  final Color color;
  const _Alert(this.key, this.emergencyId, this.title, this.sub, this.time, this.icon, this.color);
}

class AlertsBell extends ConsumerStatefulWidget {
  const AlertsBell({super.key});

  @override
  ConsumerState<AlertsBell> createState() => _AlertsBellState();
}

class _AlertsBellState extends ConsumerState<AlertsBell> {
  static const _storageKey = 'resq_seen_alerts';

  final Set<String> _seen = {};
  Set<String>? _known; 

  @override
  void initState() {
    super.initState();
    _known = ref.read(emergenciesProvider).value?.map((e) => e.id).toSet();
    try {
      final saved = web.window.localStorage.getItem(_storageKey);
      if (saved != null) _seen.addAll(saved.split(','));
    } catch (_) {
    }
  }

  void _markSeen(List<_Alert> alerts) {
    setState(() => _seen.addAll(alerts.map((a) => a.key)));
    final keys = _seen.toList();
    final latest = keys.length > 500 ? keys.sublist(keys.length - 500) : keys;
    try {
      web.window.localStorage.setItem(_storageKey, latest.join(','));
    } catch (_) {}
  }

  void _checkNew(List<Emergency> all) {
    final known = _known;
    _known = all.map((e) => e.id).toSet();
    if (known == null) return; // first load: nothing is "new"
    final fresh = all.where((e) => !known.contains(e.id) && isActive(e.status)).toList();
    if (fresh.isEmpty) return;
    AlertSound.play();
    final e = fresh.first;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: C.redSoft,
      behavior: SnackBarBehavior.floating,
      width: 440,
      duration: const Duration(seconds: 6),
      content: Text('New SOS: ${typeLabel(e.type)} at ${e.place}',
          maxLines: 2, style: const TextStyle(color: Colors.white)),
      action: SnackBarAction(
          label: 'View', textColor: Colors.white, onPressed: () => openIncident(ref, e.id)),
    ));
  }

  /// Only the latest problem of each open incident that still has no team.
  List<_Alert> _alerts(List<Emergency> all, List<Assignment> offers) {
    final list = <_Alert>[];
    for (final e in all.where((e) => isActive(e.status))) {
      final code = '${typeLabel(e.type)} ${e.code}';
      if (e.status == 'unassigned') {
        list.add(_Alert('un:${e.id}', e.id, 'No team found', '$code · ${e.place}', e.createdAt,
            Icons.warning_amber_rounded, C.redSoft));
        continue;
      }
      // Accepted or further: nothing left to act on.
      if (!awaitingTeam(e.status)) continue;

      Assignment? last;
      DateTime? lastTime;
      for (final a in offers) {
        if (a.emergencyId != e.id) continue;
        if (a.status != AssignmentStatus.rejected && a.status != AssignmentStatus.expired) {
          continue;
        }
        final time = a.respondedAt ?? a.expiresAt ?? a.offeredAt;
        if (lastTime == null || time.isAfter(lastTime)) {
          last = a;
          lastTime = time;
        }
      }
      if (last == null) continue;
      final rejected = last.status == AssignmentStatus.rejected;
      list.add(_Alert(
          '${rejected ? 'rej' : 'exp'}:${last.id}',
          e.id,
          rejected ? '${last.teamName} rejected' : '${last.teamName} did not answer',
          rejected ? '$code · ${last.rejectReason ?? 'No reason given'}' : code,
          lastTime!,
          rejected ? Icons.close : Icons.timer_off_outlined,
          rejected ? C.redSoft : C.amber));
    }
    list.sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(emergenciesProvider, (_, next) {
      final all = next.value;
      if (all != null) _checkNew(all);
    });
    final all = ref.watch(emergenciesProvider).value ?? const <Emergency>[];
    final offers = ref.watch(assignmentsProvider).value ?? const <Assignment>[];
    final alerts = _alerts(all, offers);
    final unread = alerts.where((a) => !_seen.contains(a.key)).toList();

    return PopupMenuButton<String>(
      tooltip: 'Alerts',
      color: C.panel,
      offset: const Offset(0, 44),
      constraints: const BoxConstraints(minWidth: 340, maxWidth: 340, maxHeight: 420),
      onOpened: () => _markSeen(alerts),
      onSelected: (id) => openIncident(ref, id),
      itemBuilder: (_) => unread.isEmpty
          ? [const PopupMenuItem<String>(enabled: false, child: Text('No new alerts'))]
          : [
              for (final a in unread.take(20))
                PopupMenuItem<String>(
                  value: a.emergencyId,
                  child: Row(
                    children: [
                      Icon(a.icon, size: 20, color: a.color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.title,
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700, color: C.text)),
                            Text(a.sub,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: C.muted)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(clockText(a.time),
                          style: const TextStyle(fontSize: 11, color: C.muted)),
                    ],
                  ),
                ),
            ],
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Badge(
          isLabelVisible: unread.isNotEmpty,
          label: Text('${unread.length}'),
          backgroundColor: C.red,
          textColor: Colors.white,
          child: const Icon(Icons.notifications_none, color: C.body),
        ),
      ),
    );
  }
}