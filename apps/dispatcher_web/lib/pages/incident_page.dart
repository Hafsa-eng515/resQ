import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class IncidentPage extends ConsumerWidget {
  const IncidentPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedIdProvider);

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
                style: FilledButton.styleFrom(backgroundColor: C.red, foregroundColor: C.bg),
                child: const Text('Back to queue'),
              ),
            ],
          ),
        );
      }

      final sc = statusColor(e.status);
      final waiting = needsAttention(e.status);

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
                        Text('EMERGENCY QUEUE / ${incidentCode(e.id)}',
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
                    Icon(waiting ? Icons.warning_amber_rounded : Icons.info_outline, color: sc),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${priorityLabel(e.priority)} · ${waiting ? 'Awaiting assignment' : statusLabel(e.status)}',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15, color: sc)),
                          const SizedBox(height: 2),
                          Text('Reported at ${clockText(e.createdAt)} · ${timeAgo(e.createdAt)}',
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
                        _historyPanel(e),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: _assignPanel(e)),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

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
                    title: '${e.lat.toStringAsFixed(5)}, ${e.lng.toStringAsFixed(5)}',
                    sub: 'GPS location shared'),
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
              icon: Icons.photo_outlined, title: 'No media attached', sub: 'Photo and video come in Phase 10'),
        ],
      ),
    );
  }

  Widget _historyPanel(Emergency e) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Status history', style: heading(18)),
          const SizedBox(height: 4),
          const Text('Full step-by-step log arrives in Phase 7',
              style: TextStyle(color: C.muted, fontSize: 12)),
          const SizedBox(height: 14),
          _TimelineRow(
            icon: Icons.check,
            color: C.green,
            title: 'Report received',
            sub: 'Created by citizen',
            time: clockText(e.createdAt),
          ),
          if (e.status != 'new' && e.status != 'pending')
            _TimelineRow(
              icon: Icons.sync,
              color: statusColor(e.status),
              title: statusLabel(e.status),
              sub: 'Current status',
              time: 'Now',
              current: true,
            )
          else
            _TimelineRow(
              icon: Icons.hourglass_top,
              color: C.amber,
              title: 'Awaiting team assignment',
              sub: 'No unit assigned yet',
              time: 'Current',
              current: true,
            ),
        ],
      ),
    );
  }

  Widget _assignPanel(Emergency e) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Assign response team', style: heading(18)),
          const SizedBox(height: 4),
          Text('This incident needs a ${e.type} team.',
              style: const TextStyle(color: C.muted, fontSize: 12)),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: C.panel2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: C.border),
            ),
            child: const Column(
              children: [
                Icon(Icons.groups_outlined, color: C.muted, size: 28),
                SizedBox(height: 8),
                Text('No teams yet',
                    style: TextStyle(fontWeight: FontWeight.w600, color: C.text)),
                SizedBox(height: 4),
                Text(
                    'Available teams, ETA and the auto-assign offer appear here after Phase 6.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: C.muted, height: 1.4)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(onPressed: null, child: Text('Assign team')),
          ),
        ],
      ),
    );
  }
}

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
