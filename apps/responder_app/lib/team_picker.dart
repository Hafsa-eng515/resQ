import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'theme.dart';

class TeamPicker extends StatefulWidget {
  final String assignmentId;
  final String memberState;
  const TeamPicker({super.key, required this.assignmentId, required this.memberState});

  @override
  State<TeamPicker> createState() => _TeamPickerState();
}

class _TeamPickerState extends State<TeamPicker> {
  List<RosterMember>? _members;
  final Set<String> _selected = {};
  bool _sending = false;
  String? _error;
  int _request = 0;
  static const _offline = 'No internet. Trying again...';
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void didUpdateWidget(TeamPicker old) {
    super.didUpdateWidget(old);
    if (old.memberState != widget.memberState) _load();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final members = await OfferService.roster(widget.assignmentId);
      if (!mounted || request != _request) return;
      setState(() {
        _members = members;
        if (_error == _offline) _error = null; // internet is back
        _selected.removeWhere((id) => !members.any((m) => m.id == id && m.isFree));
      });
    } catch (_) {
      if (mounted && request == _request) setState(() => _error = _offline);
    }
  }

  Future<void> _send(List<String> ids) async {
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await OfferService.sendMembers(widget.assignmentId, ids);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = error;
      if (error == null) _selected.clear();
    });
    await _load();
  }

  (String, Color) _status(RosterMember m) {
    if (m.response == 'acknowledged') return ('Acknowledged', C.green);
    if (m.response == 'assigned') return ('Waiting for answer', C.amber);
    if (m.response == 'declined') return ('Declined', C.red);
    if (m.isFree) return ('Free', C.green);
    return (m.dutyStatus == 'busy' ? 'Busy' : 'Off duty', C.muted);
  }

  @override
  Widget build(BuildContext context) {
    final members = _members;
    if (members == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: _error == null
            ? const LinearProgressIndicator(color: C.primary)
            : Text(_error!, style: const TextStyle(color: C.red, fontSize: 12)),
      );
    }
    final free = [for (final m in members) if (m.isFree) m.id];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 28, color: C.border),
        const Text('Send your team',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: C.text)),
        for (final m in members)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            activeColor: C.primary,
            controlAffinity: ListTileControlAffinity.leading,
            value: _selected.contains(m.id),
            onChanged: !m.isFree || _sending
                ? null
                : (v) => setState(() => v == true ? _selected.add(m.id) : _selected.remove(m.id)),
            title: Text(m.name, style: const TextStyle(fontSize: 14, color: C.text)),
            secondary: Text(_status(m).$1,
                style: TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w600, color: _status(m).$2)),
          ),
        if (_error != null)
          Text(_error!, style: const TextStyle(color: C.red, fontSize: 12)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _sending || free.isEmpty ? null : () => _send(free),
                child: const Text('Send all free'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed:
                    _sending || _selected.isEmpty ? null : () => _send(_selected.toList()),
                style: FilledButton.styleFrom(
                    backgroundColor: C.primary, foregroundColor: Colors.white),
                child: Text('Send selected (${_selected.length})'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}