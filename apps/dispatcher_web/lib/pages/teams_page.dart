import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/team_dialogs.dart';

Color _teamColor(String type) {
  switch (type) {
    case TeamType.fire:
      return typeColor('fire');
    case TeamType.medical:
      return typeColor('medical');
    case TeamType.police:
      return const Color(0xFF475569);
    default:
      return typeColor('flood'); 
  }
}

IconData _teamIcon(String type) {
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

String _availLabel(TeamAvailability a) {
  switch (a) {
    case TeamAvailability.available:
      return 'Available';
    case TeamAvailability.onAssignment:
      return 'On assignment';
    case TeamAvailability.offline:
      return 'Offline';
  }
}

Color _availColor(TeamAvailability a) {
  switch (a) {
    case TeamAvailability.available:
      return C.green;
    case TeamAvailability.onAssignment:
      return C.amber;
    case TeamAvailability.offline:
      return C.muted;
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

class TeamsPage extends ConsumerStatefulWidget {
  const TeamsPage({super.key});

  @override
  ConsumerState<TeamsPage> createState() => _TeamsPageState();
}

class _TeamsPageState extends ConsumerState<TeamsPage> {
  String _query = '';
  String? _type;
  TeamAvailability? _avail;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final board = ref.watch(teamBoardProvider);
    return board.when(
      loading: () => const Center(child: CircularProgressIndicator(color: C.primary)),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text('Could not load teams.\n$e',
              textAlign: TextAlign.center, style: const TextStyle(color: C.muted)),
        ),
      ),
      data: _content,
    );
  }

  Widget _content(List<Team> teams) {
    final q = _query.trim().toLowerCase();
    final filtered = teams.where((t) {
      if (_type != null && t.type != _type) return false;
      if (_avail != null && t.availability != _avail) return false;
      if (q.isNotEmpty && !'${t.name} ${t.station ?? ''}'.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    final selected =
        filtered.where((t) => t.id == _selectedId).firstOrNull ?? filtered.firstOrNull;

    final available =
        teams.where((t) => t.availability == TeamAvailability.available).length;
    final onAssignment =
        teams.where((t) => t.availability == TeamAvailability.onAssignment).length;
    final offline =
        teams.where((t) => t.availability == TeamAvailability.offline).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FadeSlideIn(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: PageHeader(
                    title: 'Teams & responders',
                    subtitle: 'Manage availability, station coverage and responder rosters.',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => showAddResponderDialog(context, initialTeamId: selected?.id),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add responder'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: C.text,
                    side: const BorderSide(color: C.border2),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: () async {
                    final id = await showAddTeamDialog(context);
                    if (id != null && mounted) setState(() => _selectedId = id);
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add team'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: C.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FadeSlideIn(
            index: 1,
            child: Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Registered teams',
                    value: teams.length,
                    caption: 'Across all stations',
                    icon: Icons.groups_outlined,
                    color: C.blue,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: StatCard(
                    label: 'Available',
                    value: available,
                    caption: 'Ready for assignment',
                    icon: Icons.check_circle_outline,
                    color: C.green,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: StatCard(
                    label: 'On assignment',
                    value: onAssignment,
                    caption: 'Responding to open cases',
                    icon: Icons.directions_run,
                    color: C.amber,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: StatCard(
                    label: 'Offline',
                    value: offline,
                    caption: 'Not eligible for assignment',
                    icon: Icons.power_settings_new,
                    color: C.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: FadeSlideIn(
              index: 2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _listPanel(filtered, selected, teams.length)),
                  const SizedBox(width: 16),
                  SizedBox(width: 340, child: _detailPanel(selected)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Left: search, filters, table ----------
  Widget _listPanel(List<Team> filtered, Team? selected, int total) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _searchField()),
              const SizedBox(width: 10),
              _filterDropdown<String>(
                allLabel: 'All types',
                value: _type,
                options: [for (final t in TeamType.all) (t, typeLabel(t))],
                onChanged: (v) => setState(() => _type = v),
              ),
              const SizedBox(width: 10),
              _filterDropdown<TeamAvailability>(
                allLabel: 'All statuses',
                value: _avail,
                options: [
                  for (final a in TeamAvailability.values) (a, _availLabel(a)),
                ],
                onChanged: (v) => setState(() => _avail = v),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(flex: 3, child: _HeaderText('Team')),
                Expanded(flex: 2, child: _HeaderText('Type')),
                Expanded(flex: 3, child: _HeaderText('Station / area')),
                Expanded(flex: 3, child: _HeaderText('Availability')),
                SizedBox(width: 18),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1, color: C.border),
          const SizedBox(height: 6),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      total == 0
                          ? 'No teams yet. Tap "Add team" to create one.'
                          : 'No teams match your search.',
                      style: const TextStyle(color: C.muted),
                    ),
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 2),
                    itemBuilder: (_, i) =>
                        _teamRow(filtered[i], filtered[i].id == selected?.id),
                  ),
          ),
          const SizedBox(height: 8),
          Text('Showing ${filtered.length} of $total teams',
              style: const TextStyle(fontSize: 12, color: C.muted)),
        ],
      ),
    );
  }

  Widget _searchField() {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c),
        );
    return TextField(
      onChanged: (v) => setState(() => _query = v),
      style: const TextStyle(fontSize: 13, color: C.text),
      decoration: InputDecoration(
        hintText: 'Search teams',
        hintStyle: const TextStyle(color: C.muted, fontSize: 13),
        prefixIcon: const Icon(Icons.search, size: 18, color: C.muted),
        isDense: true,
        filled: true,
        fillColor: C.panel,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: border(C.border),
        enabledBorder: border(C.border),
        focusedBorder: border(C.primary),
      ),
    );
  }

  Widget _filterDropdown<T>({
    required String allLabel,
    required T? value,
    required List<(T, String)> options,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: C.panel,
        border: Border.all(color: C.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T?>(
          value: value,
          icon: const Icon(Icons.keyboard_arrow_down, size: 18, color: C.muted),
          style: const TextStyle(fontSize: 13, color: C.text),
          dropdownColor: C.panel,
          items: [
            DropdownMenuItem<T?>(value: null, child: Text(allLabel)),
            for (final o in options) DropdownMenuItem<T?>(value: o.$1, child: Text(o.$2)),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _teamRow(Team t, bool selected) {
    final color = _teamColor(t.type);
    final a = t.availability;
    return Material(
      color: selected ? C.primarySoft : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _selectedId = t.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(_teamIcon(t.type), size: 16, color: color),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(t.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(typeLabel(t.type),
                    style: const TextStyle(fontSize: 13, color: C.body)),
              ),
              Expanded(
                flex: 3,
                child: Text(t.station ?? '—',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: C.body)),
              ),
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Pill(_availLabel(a), _availColor(a)),
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: C.muted),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Right: team detail (scrolls, button stays at the bottom) ----------
  Widget _detailPanel(Team? team) {
    if (team == null) {
      return const Panel(
        child: Center(
          child: Text('Select a team to see its roster.', style: TextStyle(color: C.muted)),
        ),
      );
    }
    final color = _teamColor(team.type);
    final a = team.availability;
    return Panel(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_teamIcon(team.type), color: color, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(team.name,
                                overflow: TextOverflow.ellipsis, style: heading(17)),
                            Text(
                                '${typeLabel(team.type)} response · ${team.station ?? 'No station'}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: C.muted)),
                          ],
                        ),
                      ),
                      Pill(_availLabel(a), _availColor(a)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _infoTile(
                    Icons.place_outlined,
                    team.station ?? team.name,
                    'Base · ${team.baseLat.toStringAsFixed(4)}, ${team.baseLng.toStringAsFixed(4)}',
                  ),
                  const SizedBox(height: 10),
                  _infoTile(
                    Icons.schedule,
                    team.shiftText ?? 'Shift not set',
                    'Current shift',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Responders',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14, color: C.text)),
                      const Spacer(),
                      Pill('${team.onDutyCount} on duty', C.green),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (team.members.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text('No members linked to this team.',
                          style: TextStyle(fontSize: 13, color: C.muted)),
                    )
                  else
                    for (var i = 0; i < team.members.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        child: Row(
                          children: [
                            Icon(Icons.circle,
                                size: 9, color: _dutyColor(team.members[i].dutyStatus)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(team.members[i].name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: C.text)),
                            ),
                            Text(team.members[i].roleLabel,
                                style: const TextStyle(fontSize: 12, color: C.muted)),
                          ],
                        ),
                      ),
                      if (i < team.members.length - 1)
                        const Divider(height: 1, color: C.border),
                    ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => showEditTeamDialog(context, team.id),
              icon: const Icon(Icons.edit_outlined, size: 16),
              label: const Text('Edit team and roster'),
              style: OutlinedButton.styleFrom(
                foregroundColor: C.text,
                side: const BorderSide(color: C.border2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.panel2,
        border: Border.all(color: C.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: C.primarySoft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: C.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w700, color: C.text)),
                Text(subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: C.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderText extends StatelessWidget {
  final String text;
  const _HeaderText(this.text);

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, color: C.muted));
}