import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import '../services/address_service.dart';
import '../services/map_service.dart';
import '../theme.dart';
import 'common.dart';

Color teamTypeColor(String type) {
  switch (type) {
    case TeamType.fire:
      return typeColor('fire');
    case TeamType.medical:
      return typeColor('medical');
    case TeamType.police:
      return const Color(0xFF475569);
    default:
      return typeColor('flood'); // rescue
  }
}

IconData teamTypeIcon(String type) {
  switch (type) {
    case TeamType.fire:
      return Icons.local_fire_department;
    case TeamType.medical:
      return Icons.medical_services;
    case TeamType.police:
      return Icons.local_police;
    default:
      return Icons.health_and_safety;
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

InputDecoration _dec(String label, {String? hint, Widget? suffix}) {
  OutlineInputBorder b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(color: C.muted, fontSize: 13),
    hintStyle: const TextStyle(color: C.muted, fontSize: 13),
    floatingLabelStyle: const TextStyle(color: C.primary),
    filled: true,
    fillColor: C.panel2,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: b(C.border),
    enabledBorder: b(C.border),
    focusedBorder: b(C.primary),
    suffixIcon: suffix,
  );
}

Widget _fieldLabel(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
    );

class _DialogFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final double width;
  const _DialogFrame({
    required this.title,
    this.subtitle,
    required this.child,
    this.width = 520,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: C.panel,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: C.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: heading(20)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(subtitle!,
                              style: const TextStyle(fontSize: 13, color: C.muted)),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: C.muted),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String text;
  const _ErrorBox(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.red.withValues(alpha: 0.10),
        border: Border.all(color: C.red.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 18, color: C.redSoft),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, color: C.redSoft)),
          ),
        ],
      ),
    );
  }
}

class _OkBox extends StatelessWidget {
  final String text;
  const _OkBox(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.green.withValues(alpha: 0.10),
        border: Border.all(color: C.green.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 18, color: C.green),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, color: C.green)),
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const _PrimaryButton({required this.label, required this.busy, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: C.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: C.primary.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _OutlineAction extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _OutlineAction({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: C.text,
          side: const BorderSide(color: C.border2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String type;
  final bool selected;
  final VoidCallback onTap;
  const _TypeChip({required this.type, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = teamTypeColor(type);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : C.panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : C.border, width: selected ? 1.5 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(teamTypeIcon(type), size: 18, color: color),
            const SizedBox(width: 8),
            Text(typeLabel(type),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? C.text : C.body)),
          ],
        ),
      ),
    );
  }
}

class _SegButton extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  const _SegButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? C.primarySoft : C.panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? C.primary : C.border, width: selected ? 1.5 : 1),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: !enabled ? C.border2 : (selected ? C.primary : C.body))),
      ),
    );
  }
}

class _TimePick extends StatelessWidget {
  final String label;
  final (int, int) value;
  final ValueChanged<(int, int)> onChanged;
  const _TimePick({required this.label, required this.value, required this.onChanged});

  Widget _box(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: C.panel2,
          border: Border.all(color: C.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: DropdownButtonHideUnderline(child: child),
      );

  @override
  Widget build(BuildContext context) {
    final minutes = <int>{0, 15, 30, 45, value.$2}.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fieldLabel(label),
        Row(
          children: [
            _box(DropdownButton<int>(
              value: value.$1,
              dropdownColor: C.panel,
              style: const TextStyle(fontSize: 14, color: C.text),
              icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: C.muted),
              items: [
                for (var h = 0; h < 24; h++)
                  DropdownMenuItem(value: h, child: Text(_two(h))),
              ],
              onChanged: (h) {
                if (h != null) onChanged((h, value.$2));
              },
            )),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Text(':', style: TextStyle(fontWeight: FontWeight.w700, color: C.muted)),
            ),
            _box(DropdownButton<int>(
              value: value.$2,
              dropdownColor: C.panel,
              style: const TextStyle(fontSize: 14, color: C.text),
              icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: C.muted),
              items: [
                for (final m in minutes) DropdownMenuItem(value: m, child: Text(_two(m))),
              ],
              onChanged: (m) {
                if (m != null) onChanged((value.$1, m));
              },
            )),
          ],
        ),
      ],
    );
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => _DialogFrame(
      title: title,
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: const TextStyle(fontSize: 14, color: C.body, height: 1.45)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _OutlineAction(
                    label: 'Cancel', onPressed: () => Navigator.of(ctx).pop(false)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PrimaryButton(
                    label: confirmLabel,
                    busy: false,
                    onPressed: () => Navigator.of(ctx).pop(true)),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

// Team form (used by Add team and by Edit team)
class TeamFormData {
  final String name;
  final String type;
  final String station;
  final String shiftStart;
  final String shiftEnd;
  final double lat;
  final double lng;
  const TeamFormData({
    required this.name,
    required this.type,
    required this.station,
    required this.shiftStart,
    required this.shiftEnd,
    required this.lat,
    required this.lng,
  });
}

(int, int) _parseTime(String? hhmm, (int, int) fallback) {
  if (hhmm == null || hhmm.length < 5) return fallback;
  final h = int.tryParse(hhmm.substring(0, 2));
  final m = int.tryParse(hhmm.substring(3, 5));
  if (h == null || m == null) return fallback;
  return (h, m);
}

class TeamForm extends StatefulWidget {
  final Team? initial;
  final String submitLabel;
  final String? successMessage;
  final Future<void> Function(TeamFormData data) onSubmit;
  const TeamForm({
    super.key,
    this.initial,
    required this.submitLabel,
    this.successMessage,
    required this.onSubmit,
  });

  @override
  State<TeamForm> createState() => _TeamFormState();
}

class _TeamFormState extends State<TeamForm> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initial?.name ?? '');
  late final TextEditingController _station =
      TextEditingController(text: widget.initial?.station ?? '');
  late String _type = widget.initial?.type ?? TeamType.fire;
  late (int, int) _start = _parseTime(widget.initial?.shiftStart, (7, 0));
  late (int, int) _end = _parseTime(widget.initial?.shiftEnd, (15, 0));
  LatLng? _point;
  bool _busy = false;
  String? _error;
  String? _notice;
  bool _stationAuto = false; // true while the station text came from the map
  bool _looking = false;
  int _lookupId = 0;

  @override
  void initState() {
    super.initState();
    final t = widget.initial;
    if (t != null) _point = LatLng(t.baseLat, t.baseLng);
  }

  @override
  void dispose() {
    _name.dispose();
    _station.dispose();
    super.dispose();
  }

  /// Fills the station field with the area name of the tapped point,
  /// but never overwrites something the dispatcher typed themselves.
  Future<void> _suggestStation(LatLng p) async {
    if (_station.text.trim().isNotEmpty && !_stationAuto) return;
    final id = ++_lookupId;
    setState(() => _looking = true);
    final name = await AddressService.areaName(p.latitude, p.longitude);
    if (!mounted || id != _lookupId) return;
    setState(() => _looking = false);
    if (name != null && (_station.text.trim().isEmpty || _stationAuto)) {
      _station.text = name;
      _stationAuto = true;
    }
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter a team name.');
      return;
    }
    if (_point == null) {
      setState(() => _error = 'Tap the map to set the station location.');
      return;
    }
    if (_start == _end) {
      setState(() => _error = 'Shift start and end cannot be the same time.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.onSubmit(TeamFormData(
        name: name,
        type: _type,
        station: _station.text.trim(),
        shiftStart: '${_two(_start.$1)}:${_two(_start.$2)}',
        shiftEnd: '${_two(_end.$1)}:${_two(_end.$2)}',
        lat: _point!.latitude,
        lng: _point!.longitude,
      ));
      if (mounted) setState(() => _notice = widget.successMessage);
    } on TeamServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _name,
                  style: const TextStyle(fontSize: 14, color: C.text),
                  decoration: _dec('Team name'),
                ),
                const SizedBox(height: 16),
                _fieldLabel('Type'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in TeamType.all)
                      _TypeChip(
                        type: t,
                        selected: _type == t,
                        onTap: () => setState(() => _type = t),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _station,
                  onChanged: (_) => _stationAuto = false,
                  style: const TextStyle(fontSize: 14, color: C.text),
                  decoration: _dec(
                    'Station or area',
                    hint: 'e.g. Liberty Station',
                    suffix: _looking
                        ? const Padding(
                            padding: EdgeInsets.all(13),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: C.primary),
                            ),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _TimePick(
                          label: 'Shift starts',
                          value: _start,
                          onChanged: (v) => setState(() => _start = v)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _TimePick(
                          label: 'Shift ends',
                          value: _end,
                          onChanged: (v) => setState(() => _end = v)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _fieldLabel('Base location'),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    height: 210,
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: _point ?? MapService.defaultCenter,
                        initialZoom: 13,
                        onTap: (_, p) {
                          setState(() => _point = p);
                          _suggestStation(p);
                        },
                      ),
                      children: [
                        MapService.tileLayer(),
                        if (_point != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: _point!,
                                width: 40,
                                height: 40,
                                alignment: Alignment.topCenter,
                                child: const Icon(Icons.location_on, size: 38, color: C.red),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _point == null
                      ? 'Tap the map to place the station. The area name fills in by itself.'
                      : '${_point!.latitude.toStringAsFixed(5)}, ${_point!.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(fontSize: 12, color: C.muted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_error != null) ...[_ErrorBox(_error!), const SizedBox(height: 10)],
        if (_notice != null) ...[_OkBox(_notice!), const SizedBox(height: 10)],
        _PrimaryButton(label: widget.submitLabel, busy: _busy, onPressed: _submit),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Add team
// ---------------------------------------------------------------------------
/// Returns the new team id, or null if the dialog was closed.
Future<String?> showAddTeamDialog(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _AddTeamDialog());

class _AddTeamDialog extends StatelessWidget {
  const _AddTeamDialog();

  @override
  Widget build(BuildContext context) {
    return _DialogFrame(
      title: 'Add team',
      subtitle: 'Create a response team. Add its responders afterwards.',
      width: 560,
      child: TeamForm(
        submitLabel: 'Create team',
        onSubmit: (d) async {
          final id = await TeamService.createTeam(
            name: d.name,
            type: d.type,
            station: d.station,
            shiftStart: d.shiftStart,
            shiftEnd: d.shiftEnd,
            lat: d.lat,
            lng: d.lng,
          );
          if (context.mounted) Navigator.of(context).pop(id);
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Edit team and roster
// ---------------------------------------------------------------------------
Future<void> showEditTeamDialog(BuildContext context, String teamId) =>
    showDialog<void>(context: context, builder: (_) => _EditTeamDialog(teamId: teamId));

class _EditTeamDialog extends ConsumerWidget {
  final String teamId;
  const _EditTeamDialog({required this.teamId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teams = ref.watch(teamBoardProvider).value ?? const <Team>[];
    final team = teams.where((t) => t.id == teamId).firstOrNull;

    if (team == null) {
      return const _DialogFrame(
        title: 'Edit team and roster',
        width: 420,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: Text('Loading team...', style: TextStyle(color: C.muted))),
        ),
      );
    }

    return _DialogFrame(
      title: team.name,
      subtitle: 'Edit the team details and manage its responders.',
      width: 1000,
      child: SizedBox(
        height: 540,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: TeamForm(
                key: ValueKey(team.id),
                initial: team,
                submitLabel: 'Save changes',
                successMessage: 'Team details saved.',
                onSubmit: (d) => TeamService.updateTeam(
                  teamId: team.id,
                  name: d.name,
                  type: d.type,
                  station: d.station,
                  shiftStart: d.shiftStart,
                  shiftEnd: d.shiftEnd,
                  lat: d.lat,
                  lng: d.lng,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: VerticalDivider(width: 1, color: C.border),
            ),
            Expanded(flex: 6, child: _RosterPanel(teamId: team.id)),
          ],
        ),
      ),
    );
  }
}

String _dutyLabel(String s) {
  switch (s) {
    case DutyStatus.onDuty:
      return 'On duty';
    case DutyStatus.busy:
      return 'Busy';
    default:
      return 'Off duty';
  }
}

Color _dutyColor(String s) {
  switch (s) {
    case DutyStatus.onDuty:
      return C.green;
    case DutyStatus.busy:
      return C.amber;
    default:
      return C.muted;
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

class _RosterPanel extends ConsumerStatefulWidget {
  final String teamId;
  const _RosterPanel({required this.teamId});

  @override
  ConsumerState<_RosterPanel> createState() => _RosterPanelState();
}

class _RosterPanelState extends ConsumerState<_RosterPanel> {
  String? _msg;
  bool _isError = false;
  bool _busy = false;

  Future<void> _do(Future<void> Function() action, String okText) async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      await action();
      if (mounted) {
        setState(() {
          _msg = okText;
          _isError = false;
        });
      }
    } on TeamServiceException catch (e) {
      if (mounted) {
        setState(() {
          _msg = e.message;
          _isError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onAction(String value, Team team, TeamMember m) async {
    switch (value) {
      case 'edit':
        {
          final ok = await showDialog<bool>(
            context: context,
            builder: (_) => _MemberEditDialog(member: m),
          );
          if (ok == true && mounted) {
            setState(() {
              _msg = 'Responder updated.';
              _isError = false;
            });
          }
        }
      case 'leader':
        {
          final oldLeader = team.leader;
          final ok = await _confirm(
            context,
            title: 'Make ${m.name} the team leader?',
            message: oldLeader == null
                ? '${m.name} will receive offers for ${team.name}.'
                : '${m.name} will receive offers for ${team.name}. ${oldLeader.name} becomes a regular member.',
            confirmLabel: 'Make leader',
          );
          if (ok) await _do(() => TeamService.setLeader(team.id, m.userId), '${m.name} is now the team leader.');
        }
      case 'move':
        {
          final to = await showDialog<String>(
            context: context,
            builder: (_) => _MoveMemberDialog(member: m, currentTeamId: team.id),
          );
          if (to != null) {
            await _do(() => TeamService.moveMember(m.userId, to), '${m.name} was moved.');
          }
        }
      case 'duty':
        await _do(
          () => TeamService.setMemberDuty(m.userId, !m.isOnDuty),
          m.isOnDuty ? '${m.name} is now off duty.' : '${m.name} is now on duty.',
        );
    }
  }

  Widget _row(Team team, TeamMember m) {
    final color = _dutyColor(m.dutyStatus);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: m.isLeader ? C.primarySoft : C.panel2,
              shape: BoxShape.circle,
              border: Border.all(color: m.isLeader ? C.primary : C.border),
            ),
            child: Text(_initials(m.name),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: m.isLeader ? C.primary : C.body)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
                Text(m.roleLabel,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: C.muted)),
              ],
            ),
          ),
          Pill(_dutyLabel(m.dutyStatus), color),
          PopupMenuButton<String>(
            tooltip: 'Actions',
            color: C.panel,
            enabled: !_busy,
            icon: const Icon(Icons.more_vert, color: C.muted, size: 20),
            onSelected: (v) => _onAction(v, team, m),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit name and role')),
              if (!m.isLeader)
                const PopupMenuItem(value: 'leader', child: Text('Make team leader')),
              if (!m.isLeader)
                const PopupMenuItem(value: 'move', child: Text('Move to another team')),
              PopupMenuItem(
                value: 'duty',
                enabled: !m.isBusy,
                child: Text(m.isOnDuty ? 'Set off duty' : 'Set on duty'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teams = ref.watch(teamBoardProvider).value ?? const <Team>[];
    final team = teams.where((t) => t.id == widget.teamId).firstOrNull;
    if (team == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Roster (${team.members.length})',
                style: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w700, color: C.text)),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: () => showAddResponderDialog(context, initialTeamId: team.id),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 17),
              label: const Text('Add responder'),
              style: OutlinedButton.styleFrom(
                foregroundColor: C.primary,
                side: const BorderSide(color: C.primary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_msg != null) ...[
          _isError ? _ErrorBox(_msg!) : _OkBox(_msg!),
          const SizedBox(height: 10),
        ],
        Expanded(
          child: team.members.isEmpty
              ? const Center(
                  child: Text('No responders yet. Tap "Add responder" to create a login.',
                      textAlign: TextAlign.center, style: TextStyle(color: C.muted)),
                )
              : ListView.separated(
                  itemCount: team.members.length,
                  separatorBuilder: (_, _) => const Divider(height: 1, color: C.border),
                  itemBuilder: (_, i) => _row(team, team.members[i]),
                ),
        ),
        if (team.leader == null && team.members.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('This team has no leader yet. Use the menu to make someone the leader.',
              style: TextStyle(fontSize: 12, color: C.amber)),
        ],
      ],
    );
  }
}

class _MemberEditDialog extends StatefulWidget {
  final TeamMember member;
  const _MemberEditDialog({required this.member});

  @override
  State<_MemberEditDialog> createState() => _MemberEditDialogState();
}

class _MemberEditDialogState extends State<_MemberEditDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.member.name);
  late final TextEditingController _role =
      TextEditingController(text: widget.member.designation ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().length < 2) {
      setState(() => _error = 'Please enter the full name.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await TeamService.updateMember(
        userId: widget.member.userId,
        fullName: _name.text.trim(),
        designation: _role.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on TeamServiceException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _DialogFrame(
      title: 'Edit responder',
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              style: const TextStyle(fontSize: 14, color: C.text),
              decoration: _dec('Full name'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _role,
              enabled: !widget.member.isLeader,
              style: const TextStyle(fontSize: 14, color: C.text),
              decoration: _dec(
                'Designation',
                hint: widget.member.isLeader ? 'Team lead' : 'e.g. Driver, Paramedic',
              ),
            ),
            if (widget.member.isLeader)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('The leader is shown as "Team lead".',
                    style: TextStyle(fontSize: 12, color: C.muted)),
              ),
            const SizedBox(height: 16),
            if (_error != null) ...[_ErrorBox(_error!), const SizedBox(height: 10)],
            _PrimaryButton(label: 'Save', busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

class _MoveMemberDialog extends ConsumerStatefulWidget {
  final TeamMember member;
  final String currentTeamId;
  const _MoveMemberDialog({required this.member, required this.currentTeamId});

  @override
  ConsumerState<_MoveMemberDialog> createState() => _MoveMemberDialogState();
}

class _MoveMemberDialogState extends ConsumerState<_MoveMemberDialog> {
  String? _to;

  @override
  Widget build(BuildContext context) {
    final teams = (ref.watch(teamBoardProvider).value ?? const <Team>[])
        .where((t) => t.id != widget.currentTeamId)
        .toList();
    return _DialogFrame(
      title: 'Move ${widget.member.name}',
      subtitle: 'Choose the team this responder should join.',
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (teams.isEmpty)
            const Text('There is no other team yet.', style: TextStyle(color: C.muted))
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: C.panel2,
                border: Border.all(color: C.border),
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _to,
                  isExpanded: true,
                  hint: const Text('Select a team',
                      style: TextStyle(fontSize: 14, color: C.muted)),
                  dropdownColor: C.panel,
                  style: const TextStyle(fontSize: 14, color: C.text),
                  icon: const Icon(Icons.keyboard_arrow_down, color: C.muted),
                  items: [
                    for (final t in teams)
                      DropdownMenuItem(
                          value: t.id, child: Text('${t.name} · ${typeLabel(t.type)}')),
                  ],
                  onChanged: (v) => setState(() => _to = v),
                ),
              ),
            ),
          const SizedBox(height: 18),
          _PrimaryButton(
            label: 'Move responder',
            busy: false,
            onPressed: _to == null ? null : () => Navigator.of(context).pop(_to),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Add responder (creates a login through the Edge Function)
// ---------------------------------------------------------------------------
Future<void> showAddResponderDialog(BuildContext context, {String? initialTeamId}) =>
    showDialog<void>(
      context: context,
      builder: (_) => _AddResponderDialog(initialTeamId: initialTeamId),
    );

String _generatePassword() {
  const chars = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final r = Random.secure();
  return List.generate(10, (_) => chars[r.nextInt(chars.length)]).join();
}

class _Created {
  final String name;
  final String email;
  final String password;
  final String team;
  const _Created(this.name, this.email, this.password, this.team);
}

class _AddResponderDialog extends ConsumerStatefulWidget {
  final String? initialTeamId;
  const _AddResponderDialog({this.initialTeamId});

  @override
  ConsumerState<_AddResponderDialog> createState() => _AddResponderDialogState();
}

class _AddResponderDialogState extends ConsumerState<_AddResponderDialog> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController(text: _generatePassword());
  final _designation = TextEditingController();
  String? _teamId;
  bool _leader = false;
  bool _obscure = false;
  bool _busy = false;
  bool _copied = false;
  String? _error;
  _Created? _created;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _designation.dispose();
    super.dispose();
  }

  Future<void> _submit(String? teamId, bool asLeader, String teamName) async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final password = _password.text;
    if (name.length < 2) {
      setState(() => _error = 'Please enter the full name.');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters.');
      return;
    }
    if (teamId == null) {
      setState(() => _error = 'Choose a team first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await TeamService.createResponder(
        email: email,
        password: password,
        fullName: name,
        teamId: teamId,
        isLeader: asLeader,
        designation: _designation.text.trim(),
      );
      if (mounted) {
        setState(() => _created = _Created(name, email.toLowerCase(), password, teamName));
      }
    } on TeamServiceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(_Created c) async {
    await Clipboard.setData(ClipboardData(
      text: 'Responder login\nName: ${c.name}\nTeam: ${c.team}\n'
          'Email: ${c.email}\nPassword: ${c.password}',
    ));
    if (mounted) setState(() => _copied = true);
  }

  void _another() {
    setState(() {
      _created = null;
      _copied = false;
      _name.clear();
      _email.clear();
      _designation.clear();
      _password.text = _generatePassword();
      _leader = false;
    });
  }

  Widget _success(_Created c) {
    Widget line(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                  width: 78,
                  child: Text(k, style: const TextStyle(fontSize: 13, color: C.muted))),
              Expanded(
                child: SelectableText(v,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
              ),
            ],
          ),
        );

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: C.green.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, size: 32, color: C.green),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text('Login created for ${c.name}', style: heading(18))),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: C.panel2,
              border: Border.all(color: C.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                line('Team', c.team),
                line('Email', c.email),
                line('Password', c.password),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Share the password privately. It is not saved anywhere in the app, so note it down now.',
            style: TextStyle(fontSize: 12, color: C.muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          _PrimaryButton(
            label: _copied ? 'Copied' : 'Copy login details',
            busy: false,
            onPressed: () => _copy(c),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _OutlineAction(label: 'Add another', onPressed: _another)),
              const SizedBox(width: 10),
              Expanded(
                child: _OutlineAction(
                    label: 'Done', onPressed: () => Navigator.of(context).pop()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teams = ref.watch(teamBoardProvider).value ?? const <Team>[];
    final teamId =
        _teamId ?? widget.initialTeamId ?? (teams.isNotEmpty ? teams.first.id : null);
    final team = teams.where((t) => t.id == teamId).firstOrNull;
    final hasLeader = team?.leader != null;
    final asLeader = _leader && !hasLeader;

    return _DialogFrame(
      title: 'Add responder',
      subtitle: 'Creates a login for a team leader or member.',
      width: 500,
      child: _created != null
          ? _success(_created!)
          : SingleChildScrollView(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _name,
                    style: const TextStyle(fontSize: 14, color: C.text),
                    decoration: _dec('Full name'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(fontSize: 14, color: C.text),
                    decoration: _dec('Email'),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: _obscure,
                    style: const TextStyle(fontSize: 14, color: C.text),
                    decoration: _dec(
                      'Password',
                      suffix: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(
                                _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                size: 18,
                                color: C.muted),
                          ),
                          IconButton(
                            tooltip: 'Generate a new password',
                            onPressed: () =>
                                setState(() => _password.text = _generatePassword()),
                            icon: const Icon(Icons.autorenew, size: 18, color: C.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _fieldLabel('Team'),
                  if (teams.isEmpty)
                    const Text('Create a team first.', style: TextStyle(color: C.muted))
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: C.panel2,
                        border: Border.all(color: C.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: teamId,
                          isExpanded: true,
                          dropdownColor: C.panel,
                          style: const TextStyle(fontSize: 14, color: C.text),
                          icon: const Icon(Icons.keyboard_arrow_down, color: C.muted),
                          items: [
                            for (final t in teams)
                              DropdownMenuItem(
                                  value: t.id,
                                  child: Text('${t.name} · ${typeLabel(t.type)}')),
                          ],
                          onChanged: (v) => setState(() => _teamId = v),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  _fieldLabel('Role'),
                  Row(
                    children: [
                      Expanded(
                        child: _SegButton(
                          label: 'Team member',
                          selected: !asLeader,
                          onTap: () => setState(() => _leader = false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SegButton(
                          label: 'Team leader',
                          selected: asLeader,
                          enabled: !hasLeader,
                          onTap: () => setState(() => _leader = true),
                        ),
                      ),
                    ],
                  ),
                  if (hasLeader)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'This team already has a leader. To change the leader, use Edit team and roster.',
                        style: TextStyle(fontSize: 12, color: C.muted),
                      ),
                    ),
                  if (!asLeader) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _designation,
                      style: const TextStyle(fontSize: 14, color: C.text),
                      decoration: _dec('Designation (optional)', hint: 'e.g. Driver, Paramedic'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_error != null) ...[_ErrorBox(_error!), const SizedBox(height: 10)],
                  _PrimaryButton(
                    label: 'Create login',
                    busy: _busy,
                    onPressed: () => _submit(teamId, asLeader, team?.name ?? ''),
                  ),
                ],
              ),
            ),
    );
  }
}