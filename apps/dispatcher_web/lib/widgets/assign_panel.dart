import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import '../theme.dart';
import 'team_dialogs.dart' show teamTypeColor, teamTypeIcon;

class AssignPanel extends ConsumerStatefulWidget {
  final Emergency emergency;
  final Assignment? current;
  const AssignPanel({super.key, required this.emergency, required this.current});

  @override
  ConsumerState<AssignPanel> createState() => _AssignPanelState();
}

class _AssignPanelState extends ConsumerState<AssignPanel> {
  final _note = TextEditingController();
  List<TeamCandidate>? _teams;
  String? _selected;
  bool _allTypes = false;
  bool _sending = false;
  String? _error;
  String? _loadError;
  int _request = 0;
  late final Timer _timer;

  bool get _reassign => widget.current != null;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _load());
  }

  @override
  void didUpdateWidget(AssignPanel old) {
    super.didUpdateWidget(old);
    if (old.current?.id != widget.current?.id) {
      _selected = null;
      _load();
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    try {
      final rows = await DispatchService.candidates(widget.emergency.id);
      if (!mounted || request != _request) return;
      setState(() {
        _teams = rows;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() => _loadError = 'Could not load teams.');
    }
  }

  Future<void> _submit(TeamCandidate team) async {
    final warning = team.warning;
    if (warning != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: C.panel,
          title: Text('Assign ${team.name} anyway?'),
          content: Text('$warning. The team may not be able to respond quickly.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true), child: const Text('Assign anyway')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await DispatchService.assign(widget.emergency.id, team.teamId, _note.text);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = error;
      if (error == null) {
        _selected = null;
        _note.clear();
      }
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    // Duty changes reload the list right away.
    ref.listen(teamBoardProvider, (_, _) => _load());

    final teams = (_teams ?? const <TeamCandidate>[])
        .where((t) => !t.isCurrent && t.hasLeader && (_allTypes || t.matchesType))
        .toList();
    final picked = teams.where((t) => t.teamId == _selected).firstOrNull;
    final reasonOk = !_reassign || _note.text.trim().length >= 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(_reassign ? 'Reassign response team' : 'Assign response team', style: heading(16)),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text('${typeLabel(widget.emergency.type)} teams')),
            const ButtonSegment(value: true, label: Text('All teams')),
          ],
          selected: {_allTypes},
          onSelectionChanged: (s) => setState(() {
            _allTypes = s.first;
            _selected = null;
          }),
        ),
        const SizedBox(height: 4),
        const Text('Nearest first', style: TextStyle(fontSize: 11, color: C.muted)),
        const SizedBox(height: 8),
        if (_loadError != null)
          TextButton(onPressed: _load, child: Text('$_loadError Tap to retry.'))
        else if (_teams == null)
          const LinearProgressIndicator(color: C.primary)
        else if (teams.isEmpty)
          const Text('No other team here. Try "All teams".',
              style: TextStyle(fontSize: 12, color: C.muted))
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              child: Column(children: [for (final t in teams) _card(t)]),
            ),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _note,
          maxLines: 2,
          maxLength: 200,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: _reassign ? 'Reason for reassignment (required)' : 'Dispatch note (optional)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_error!, style: const TextStyle(color: C.redSoft, fontSize: 12)),
          ),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: picked == null || !reasonOk || _sending ? null : () => _submit(picked),
            style: FilledButton.styleFrom(
                backgroundColor: C.primary, foregroundColor: Colors.white),
            child: _sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(_reassign
                    ? 'Confirm reassignment'
                    : picked == null
                        ? 'Select a team'
                        : 'Assign ${picked.name}'),
          ),
        ),
        const SizedBox(height: 6),
        const Text('The team leader must acknowledge a manual assignment.',
            style: TextStyle(fontSize: 12, color: C.muted)),
      ],
    );
  }

  Widget _card(TeamCandidate t) {
    final selected = t.teamId == _selected;
    final color = teamTypeColor(t.type);
    final station = t.station?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _sending ? null : () => setState(() => _selected = t.teamId),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? C.primarySoft : C.panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? C.primary : C.border, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Icon(selected ? Icons.check_box : teamTypeIcon(t.type),
                  color: selected ? C.primary : color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 13, color: C.text)),
                    Text(
                        '${station.isEmpty ? typeLabel(t.type) : station} · ${t.warning ?? 'Available'}',
                        style: TextStyle(
                            fontSize: 12, color: t.warning == null ? C.muted : C.amber)),
                  ],
                ),
              ),
              Text('${(t.distanceM / 1000).toStringAsFixed(1)} km',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: C.text)),
            ],
          ),
        ),
      ),
    );
  }
}