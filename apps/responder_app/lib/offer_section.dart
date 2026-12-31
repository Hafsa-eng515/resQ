import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'route_map.dart';
import 'status_actions.dart';
import 'team_picker.dart';
import 'theme.dart';

class OfferSection extends StatefulWidget {
  const OfferSection({super.key});

  @override
  State<OfferSection> createState() => _OfferSectionState();
}

class _OfferSectionState extends State<OfferSection> {
  List<ResponderJob> _jobs = const [];
  final Set<String> _announced = {};
  bool _sending = false;
  String? _error;
  int _request = 0;
  int _ticks = 0;
  late final Timer _timer;
  late final void Function() _stopWatching;

  @override
  void initState() {
    super.initState();
    ServerClock.sync();
    _load();
    _stopWatching = OfferService.watch(_load);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (++_ticks % 15 == 0) _load();
      if (_jobs.any((j) => j.assignment.isOffered)) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _stopWatching();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final jobs = await OfferService.fetch();
      if (!mounted || request != _request) return;
      var hasNew = false;
      for (final j in jobs) {
        if ((j.assignment.isOffered || j.myStatus == 'assigned') &&
            _announced.add(j.assignment.id)) {
          hasNew = true;
        }
      }
      if (hasNew) {
        HapticFeedback.vibrate();
        SystemSound.play(SystemSoundType.alert);
      }
      setState(() => _jobs = jobs);
    } catch (_) {
    }
  }

  Future<void> _respond(Assignment a, {required bool accept, String? reason}) async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await OfferService.respond(a.id, accept: accept, reason: reason);
    await _load();
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  Future<void> _memberRespond(Assignment a, bool accept) async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await OfferService.memberRespond(a.id, accept: accept);
    await _load();
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  Future<void> _reject(Assignment a) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );
    if (reason != null && mounted) await _respond(a, accept: false, reason: reason);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(_error!, style: const TextStyle(color: C.red, fontSize: 13)),
            ),
          if (_jobs.isEmpty) _empty() else for (final j in _jobs) _card(j),
        ],
      ),
    );
  }

  Widget _box({required Widget child, Color border = C.border, double width = 1}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: C.panel,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border, width: width),
        ),
        child: child,
      );

  Widget _empty() => _box(
        child: const Column(
          children: [
            Icon(Icons.inbox_outlined, color: C.muted, size: 30),
            SizedBox(height: 8),
            Text('No incoming assignments',
                style: TextStyle(fontWeight: FontWeight.w600, color: C.text)),
            SizedBox(height: 4),
            Text('Keep this app open to receive offers.',
                style: TextStyle(fontSize: 12, color: C.muted)),
          ],
        ),
      );

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: C.muted),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: C.body))),
          ],
        ),
      );

  Widget _card(ResponderJob job) {
    final a = job.assignment;
    final e = job.emergency;
    final offered = a.isOffered;
    final left = a.expiresAt == null
        ? null
        : (a.expiresAt!.difference(ServerClock.now()).inMilliseconds / 1000).ceil();
    final timeUp = offered && left != null && left <= 0;
    final accent = offered ? C.red : C.green;
    final type = '${e.type[0].toUpperCase()}${e.type.substring(1)}';
    final at = e.createdAt.toLocal();
    final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final clock = '$hour:${at.minute.toString().padLeft(2, '0')} ${at.hour < 12 ? 'AM' : 'PM'}';

    return _box(
      border: accent,
      width: offered ? 2 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                    !offered
                        ? (job.myStatus == null ? 'ACCEPTED' : 'YOUR ASSIGNMENT')
                        : a.isManual
                            ? 'DISPATCHER ASSIGNMENT'
                            : 'NEW OFFER',
                    style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w700,
                        color: accent)),
              ),
              Text(e.code, style: const TextStyle(fontSize: 12, color: C.muted)),
            ],
          ),
          const SizedBox(height: 6),
          Text('$type emergency',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: C.text)),
          _line(Icons.flag_outlined, '${e.priority.toUpperCase()} priority'),
          _line(Icons.place_outlined, e.place),
          _line(Icons.schedule, 'Reported at $clock'),
          if (e.description != null) _line(Icons.notes, e.description!),
          if (a.note != null) _line(Icons.support_agent, 'Dispatch note: ${a.note}'),
          if (offered && left != null) ...[
            const SizedBox(height: 14),
            Text(timeUp ? 'Time is up' : '$left s left to answer',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: C.red)),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                minHeight: 6,
                color: C.red,
                backgroundColor: C.border,
                value: (a.expiresAt!.difference(ServerClock.now()).inMilliseconds /
                        a.expiresAt!.difference(a.offeredAt).inMilliseconds)
                    .clamp(0.0, 1.0),
              ),
            ),
          ],
          if (!offered &&
              job.myStatus != 'assigned' &&
              (e.status == 'accepted' || e.status == 'on_the_way'))
            RouteMap(key: ValueKey('route-${a.id}'), lat: e.lat, lng: e.lng),
          if (!offered && (job.myStatus == null || job.myStatus == 'acknowledged'))
            StatusActions(
                key: ValueKey('status-${a.id}'),
                assignmentId: a.id,
                status: e.status,
                onChanged: _load),
          if (!offered && job.myStatus == null)
            TeamPicker(key: ValueKey(a.id), assignmentId: a.id, memberState: job.memberState),
          if (job.myStatus == 'acknowledged')
            _line(Icons.check_circle_outline, 'You acknowledged this assignment.'),
          if (job.myStatus == 'assigned') ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _sending ? null : () => _memberRespond(a, false),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: C.red, minimumSize: const Size.fromHeight(50)),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _sending ? null : () => _memberRespond(a, true),
                    style: FilledButton.styleFrom(
                        backgroundColor: C.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50)),
                    child: const Text('Acknowledge'),
                  ),
                ),
              ],
            ),
          ],
          if (offered) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                if (!a.isManual) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _sending || timeUp ? null : () => _reject(a),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: C.red, minimumSize: const Size.fromHeight(50)),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: _sending || timeUp ? null : () => _respond(a, accept: true),
                    style: FilledButton.styleFrom(
                        backgroundColor: C.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50)),
                    child: Text(a.isManual ? 'Acknowledge' : 'Accept'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _reason.text.trim();
    return AlertDialog(
      backgroundColor: C.panel,
      title: const Text('Reject this offer?'),
      content: TextField(
        controller: _reason,
        autofocus: true,
        maxLength: 200,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(labelText: 'Reason (required)'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: text.length < 3 ? null : () => Navigator.pop(context, text),
          child: const Text('Reject'),
        ),
      ],
    );
  }
}