import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared/shared.dart';
import '../providers.dart';
import '../services/map_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class LivePage extends ConsumerStatefulWidget {
  const LivePage({super.key});

  @override
  ConsumerState<LivePage> createState() => _LivePageState();
}

class _LivePageState extends ConsumerState<LivePage> {
  final _map = MapController();

  void _select(Emergency e) {
    ref.read(selectedIdProvider.notifier).select(e.id);
    try {
      _map.move(LatLng(e.lat, e.lng), 15);
    } catch (_) {
      // map not attached yet, ignore
    }
  }

  void _clear() => ref.read(selectedIdProvider.notifier).select(null);

  void _zoom(double d) {
    final c = _map.camera;
    _map.move(c.center, (c.zoom + d).clamp(3.0, 18.0).toDouble());
  }

  /// Camera that shows all given emergencies, or null if there is nothing to fit
  /// (0 or 1 emergency, or all of them at almost the same spot).
  CameraFit? _fitFor(List<Emergency> list) {
    if (list.length < 2) return null;
    final b = LatLngBounds.fromPoints([for (final e in list) LatLng(e.lat, e.lng)]);
    final tiny = (b.north - b.south).abs() < 0.0008 && (b.east - b.west).abs() < 0.0008;
    if (tiny) return null;
    return CameraFit.bounds(
      bounds: b,
      padding: const EdgeInsets.all(80),
      maxZoom: 16,
    );
  }

  void _fitAll(List<Emergency> list) {
    if (list.isEmpty) return;
    final fit = _fitFor(list);
    try {
      if (fit != null) {
        _map.fitCamera(fit);
      } else {
        _map.move(LatLng(list.first.lat, list.first.lng), 15);
      }
    } catch (_) {
      // map not attached yet, ignore
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedId = ref.watch(selectedIdProvider);

    // When a brand new emergency arrives, select it and fly the map to it.
    ref.listen<AsyncValue<List<Emergency>>>(emergenciesProvider, (prev, next) {
      final before = prev?.value;
      final now = next.value;
      if (before == null || now == null) return;
      final known = before.map((e) => e.id).toSet();
      final fresh =
          now.where((e) => !known.contains(e.id) && isActive(e.status)).toList();
      if (fresh.isEmpty) return;
      fresh.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      _select(fresh.last);
    });

    return EmergenciesBuilder(builder: (context, all, active) {
      Emergency? selected;
      for (final e in active) {
        if (e.id == selectedId) selected = e;
      }

      final critical = active.where((e) => e.priority == 'critical').length;
      final awaiting = active.where((e) => needsAttention(e.status)).toList();
      final inProgress = active
          .where((e) => ['assigned', 'accepted', 'on_the_way', 'arrived'].contains(e.status))
          .length;
      final resolved = all.where((e) => e.status == 'resolved').length;
      String oldest = 'Nothing waiting';
      if (awaiting.isNotEmpty) {
        final o = awaiting.map((e) => e.createdAt).reduce((a, b) => a.isBefore(b) ? a : b);
        oldest = 'Oldest waiting ${waitText(o)}';
      }

      final center = selected != null
          ? LatLng(selected.lat, selected.lng)
          : (active.isNotEmpty
              ? LatLng(active.first.lat, active.first.lng)
              : MapService.defaultCenter);

      return Padding(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FadeSlideIn(
              child: PageHeader(
                title: 'Live operations',
                subtitle:
                    'Monitor emergencies, track their status and assign incoming cases.',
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
                      caption: '$critical marked critical',
                      icon: Icons.flag_outlined,
                      color: C.redSoft,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StatCard(
                      label: 'Awaiting assignment',
                      value: awaiting.length,
                      caption: oldest,
                      icon: Icons.hourglass_top,
                      color: C.amber,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StatCard(
                      label: 'In progress',
                      value: inProgress,
                      caption: 'Team assigned or responding',
                      icon: Icons.directions_run,
                      color: C.blue,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: StatCard(
                      label: 'Resolved cases',
                      value: resolved,
                      caption: 'Closed so far',
                      icon: Icons.check_circle_outline,
                      color: C.green,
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
                    Expanded(child: _mapPanel(active, selected, center)),
                    const SizedBox(width: 16),
                    SizedBox(width: 390, child: _priorityPanel(active, selectedId)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // ---------- Map ----------
  Widget _mapPanel(List<Emergency> active, Emergency? selected, LatLng center) {
    // Oldest first, newest last, so newer pins are drawn on top of older ones.
    // The selected pin is always drawn last (on top of everything).
    final ordered = [...active]..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    // Emergencies at (almost) the same spot are spread in a small circle
    // on screen, so every pin stays visible and clickable.
    final groups = <String, List<Emergency>>{};
    for (final e in ordered) {
      final key = '${e.lat.toStringAsFixed(4)},${e.lng.toStringAsFixed(4)}';
      groups.putIfAbsent(key, () => []).add(e);
    }
    final offsets = <String, Offset>{};
    for (final g in groups.values) {
      if (g.length < 2) continue;
      for (var i = 0; i < g.length; i++) {
        final a = 2 * math.pi * i / g.length - math.pi / 2;
        offsets[g[i].id] = Offset(math.cos(a) * 24, math.sin(a) * 24);
      }
    }

    if (selected != null) {
      ordered.removeWhere((e) => e.id == selected.id);
      ordered.add(selected);
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: C.panel2,
        border: Border.all(color: C.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 12,
              initialCameraFit: _fitFor(active),
              onTap: (_, _) => _clear(),
            ),
            children: [
              MapService.tileLayer(),
              MarkerLayer(
                markers: [
                  for (final e in ordered)
                    Marker(
                      point: LatLng(e.lat, e.lng),
                      width: 96,
                      height: 96,
                      child: Transform.translate(
                        offset: offsets[e.id] ?? Offset.zero,
                        child: GestureDetector(
                          onTap: () => _select(e),
                          child: _Pin(e: e, selected: e.id == selected?.id),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(left: 16, top: 16, child: _legend(active.length)),
          Positioned(
            right: 16,
            top: 16,
            child: Column(
              children: [
                _zoomBtn(Icons.add, 'Zoom in', () => _zoom(1)),
                const SizedBox(height: 8),
                _zoomBtn(Icons.remove, 'Zoom out', () => _zoom(-1)),
                const SizedBox(height: 8),
                _zoomBtn(Icons.center_focus_strong_outlined, 'Show all incidents',
                    () => _fitAll(active)),
              ],
            ),
          ),
          Positioned(
            left: 16,
            bottom: 16,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)
                      .animate(anim),
                  child: child,
                ),
              ),
              child: selected == null
                  ? const SizedBox.shrink(key: ValueKey('none'))
                  : KeyedSubtree(key: ValueKey(selected.id), child: _popup(selected)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(int count) {
    Widget item(String t) => Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: 10, color: typeColor(t)),
              const SizedBox(width: 5),
              Text(typeLabel(t), style: const TextStyle(fontSize: 12, color: C.body)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
      decoration: BoxDecoration(
        color: C.panel2.withValues(alpha: 0.92),
        border: Border.all(color: C.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$count on map  ', style: const TextStyle(fontSize: 12, color: C.muted)),
          for (final t in EmergencyType.all) item(t),
        ],
      ),
    );
  }

  Widget _zoomBtn(IconData icon, String tip, VoidCallback onTap) {
    return Material(
      color: C.panel2.withValues(alpha: 0.95),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: C.border),
      ),
      child: IconButton(
        tooltip: tip,
        onPressed: onTap,
        icon: Icon(icon, color: C.text, size: 20),
      ),
    );
  }

  Widget _popup(Emergency e) {
    return Container(
      width: 350,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.panel2.withValues(alpha: 0.97),
        border: Border.all(color: C.border2),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 28)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TypeTile(e.type, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${typeLabel(e.type)} · ${incidentCode(e.id)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15, color: C.text)),
                    const SizedBox(height: 3),
                    Text(e.description ?? 'No description',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: C.body)),
                  ],
                ),
              ),
              IconButton(
                onPressed: _clear,
                tooltip: 'Close',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close, color: C.muted, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Pill(statusLabel(e.status), statusColor(e.status)),
              const SizedBox(width: 6),
              Pill(priorityLabel(e.priority), priorityColor(e.priority)),
              const Spacer(),
              TextButton(
                onPressed: () => openIncident(ref, e.id),
                child: const Text('Open incident'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------- Priority queue ----------
  Widget _priorityPanel(List<Emergency> active, String? selectedId) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Priority queue', style: heading(18)),
              const Spacer(),
              Pill('${active.length} open', C.green),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Sorted by urgency and wait time',
              style: TextStyle(color: C.muted, fontSize: 12)),
          const SizedBox(height: 12),
          Expanded(
            child: active.isEmpty
                ? const Center(
                    child: Text('No active emergencies', style: TextStyle(color: C.muted)))
                : ListView.separated(
                    itemCount: active.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final e = active[i];
                      return FadeSlideIn(
                        key: ValueKey(e.id),
                        index: i,
                        child: HoverCard(
                          selected: e.id == selectedId,
                          accent: typeColor(e.type),
                          onTap: () => _select(e),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              TypeTile(e.type, size: 38),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${typeLabel(e.type)} incident',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                            color: C.text)),
                                    const SizedBox(height: 2),
                                    Text('${e.place} · ${timeAgo(e.createdAt)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, color: C.muted)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Pill(priorityLabel(e.priority), priorityColor(e.priority)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: () => ref.read(pageProvider.notifier).go(AppPage.queue),
              style: OutlinedButton.styleFrom(
                foregroundColor: C.text,
                side: const BorderSide(color: C.border2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('View full queue'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pin extends StatelessWidget {
  final Emergency e;
  final bool selected;
  const _Pin({required this.e, required this.selected});

  @override
  Widget build(BuildContext context) {
    final color = typeColor(e.type);
    final size = selected ? 42.0 : 34.0;
    final dot = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: selected ? 3 : 2),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: selected ? 18 : 8)],
      ),
      child: Icon(typeIcon(e.type), color: C.bg, size: selected ? 22 : 18),
    );
    return Center(
      child: needsAttention(e.status) ? PulseRing(color: color, size: 34, child: dot) : dot,
    );
  }
}