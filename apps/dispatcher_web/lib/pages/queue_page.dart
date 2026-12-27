import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class QueuePage extends ConsumerStatefulWidget {
  const QueuePage({super.key});

  @override
  ConsumerState<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState extends ConsumerState<QueuePage> {
  String _q = '';
  String _priority = 'all';
  String _status = 'all';

  static const _flex = [30, 30, 14, 16, 16, 14];

  Widget _row(List<Widget> cells, {Widget? end}) => Row(
        children: [
          for (var i = 0; i < cells.length; i++) Expanded(flex: _flex[i], child: cells[i]),
          SizedBox(width: 28, child: end),
        ],
      );

  /// Team that currently holds this emergency (offer pending or accepted).
  Widget _teamCell(Emergency e, List<Assignment> asg) {
    Assignment? a;
    for (final x in asg) {
      if (x.emergencyId == e.id && x.isActive) {
        if (a == null || x.offeredAt.isAfter(a.offeredAt)) a = x;
      }
    }
    if (a == null) {
      return const Text('—', style: TextStyle(color: C.muted, fontSize: 13));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(a.teamName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
        Text(a.isOffered ? 'Offer pending' : 'Accepted',
            style: TextStyle(
                fontSize: 11, color: a.isOffered ? C.amber : C.green)),
      ],
    );
  }

  BoxDecoration? _highlight(Emergency e) {
    final fresh = ServerClock.now().difference(e.createdAt.toLocal()).inSeconds < 60;
    final color = e.status == 'unassigned'
        ? C.redSoft
        : fresh
            ? C.amber
            : null;
    if (color == null) return null;
    return BoxDecoration(
      color: color.withValues(alpha: 0.07),
      border: Border.all(color: color.withValues(alpha: 0.6)),
      borderRadius: BorderRadius.circular(10),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asg = ref.watch(assignmentsProvider).value ?? const <Assignment>[];
    return EmergenciesBuilder(builder: (context, all, active) {
      final q = _q.trim().toLowerCase();
      final filtered = active.where((e) {
        if (_priority != 'all' && e.priority != _priority) return false;
        if (_status != 'all' && e.status != _status) return false;
        if (q.isEmpty) return true;
        return e.code.toLowerCase().contains(q) ||
            e.type.contains(q) ||
            (e.description ?? '').toLowerCase().contains(q);
      }).toList();

      final critical = active.where((e) => e.priority == 'critical').length;
      final awaiting = active.where((e) => needsAttention(e.status)).length;

      // CHANGE 1: page is now scrollable
      return SingleChildScrollView(
        child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FadeSlideIn(
              child: PageHeader(
                title: 'Emergency queue',
                subtitle: 'Review incoming reports and route each incident to the right team.',
                trailing: OutlinedButton.icon(
                  onPressed: () => ref.read(pageProvider.notifier).go(AppPage.live),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Live operations'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: C.text,
                    side: const BorderSide(color: C.border2),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            FadeSlideIn(
              index: 1,
              child: Row(
                children: [
                  Expanded(
                    child: StatCard(
                        label: 'Open incidents',
                        value: active.length,
                        caption: 'Current active cases',
                        icon: Icons.list_alt_outlined,
                        color: C.blue),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StatCard(
                        label: 'Critical priority',
                        value: critical,
                        caption: 'Review first',
                        icon: Icons.flag_outlined,
                        color: C.redSoft),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StatCard(
                        label: 'Awaiting assignment',
                        value: awaiting,
                        caption: 'No team assigned yet',
                        icon: Icons.hourglass_top,
                        color: C.amber),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // CHANGE 2: fixed table height instead of Expanded
            SizedBox(
              height: 560,
              child: FadeSlideIn(
                index: 2,
                child: Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 320,
                              child: TextField(
                                onChanged: (v) => setState(() => _q = v),
                                style: const TextStyle(color: C.text, fontSize: 14),
                                decoration: InputDecoration(
                                  hintText: 'Search by ID, type or description',
                                  hintStyle: const TextStyle(color: C.muted),
                                  prefixIcon:
                                      const Icon(Icons.search, color: C.muted, size: 18),
                                  filled: true,
                                  fillColor: C.panel2,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(color: C.border),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(color: C.border),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(color: C.primary),
                                  ),
                                ),
                              ),
                            ),
                            const Spacer(),
                            _Filter(
                              value: _priority,
                              items: const {
                                'all': 'All priorities',
                                'critical': 'Critical',
                                'high': 'High',
                                'medium': 'Medium',
                                'low': 'Low',
                              },
                              onChanged: (v) => setState(() => _priority = v),
                            ),
                            const SizedBox(width: 10),
                            _Filter(
                              value: _status,
                              items: const {
                                'all': 'All statuses',
                                'new': 'New',
                                'unassigned': 'Unassigned',
                                'assigned': 'Assigned',
                                'accepted': 'Accepted',
                                'on_the_way': 'On the way',
                                'arrived': 'Arrived',
                              },
                              onChanged: (v) => setState(() => _status = v),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        color: C.panel2,
                        child: _row([
                          for (final h in [
                            'Incident',
                            'Location',
                            'Priority',
                            'Status',
                            'Assigned team',
                            'Received'
                          ])
                            Text(h,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: C.muted)),
                        ]),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text('No incidents match',
                                    style: TextStyle(color: C.muted)))
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                itemCount: filtered.length,
                                itemBuilder: (_, i) {
                                  final e = filtered[i];
                                  return FadeSlideIn(
                                    key: ValueKey(e.id),
                                    index: i,
                                    child: Container(
                                      foregroundDecoration: _highlight(e),
                                      child: HoverCard(
                                      flat: true,
                                      radius: 10,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 12),
                                      onTap: () => openIncident(ref, e.id),
                                      child: _row([
                                        Row(children: [
                                          TypeTile(e.type, size: 34),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('${typeLabel(e.type)} incident',
                                                  style: const TextStyle(
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 14,
                                                      color: C.text)),
                                              Text(e.code,
                                                  style: const TextStyle(
                                                      fontSize: 12, color: C.muted)),
                                            ],
                                          ),
                                        ]),
                                        Text(e.place,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(fontSize: 13, color: C.body)),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Pill(priorityLabel(e.priority),
                                              priorityColor(e.priority)),
                                        ),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child:
                                              Pill(statusLabel(e.status), statusColor(e.status)),
                                        ),
                                        _teamCell(e, asg),
                                        Text(timeAgo(e.createdAt),
                                            style: const TextStyle(
                                                fontSize: 13, color: C.body)),
                                      ],
                                          end: const Icon(Icons.chevron_right,
                                              color: C.muted, size: 20)),
                                    ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        decoration: const BoxDecoration(
                          border: Border(top: BorderSide(color: C.border)),
                        ),
                        child: Text(
                            'Showing ${filtered.length} of ${active.length} open incidents',
                            style: const TextStyle(fontSize: 12, color: C.muted)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
      );
    });
  }
}

class _Filter extends StatelessWidget {
  final String value;
  final Map<String, String> items;
  final ValueChanged<String> onChanged;
  const _Filter({required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: C.panel2,
        border: Border.all(color: C.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: C.panel,
          style: const TextStyle(color: C.text, fontSize: 13),
          icon: const Icon(Icons.keyboard_arrow_down, color: C.muted, size: 18),
          items: [
            for (final e in items.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}