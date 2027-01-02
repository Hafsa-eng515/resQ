import 'dart:async';
import 'dart:math';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import '../services/map_service.dart';
import '../theme.dart';

/// Incident map with the assigned team, its route, distance and ETA.
class IncidentMap extends StatefulWidget {
  final Emergency emergency;
  final String? teamName;
  const IncidentMap({super.key, required this.emergency, required this.teamName});

  @override
  State<IncidentMap> createState() => _IncidentMapState();
}

class _IncidentMapState extends State<IncidentMap> {
  LatLng? _team;
  RouteResult? _route;
  String? _routeError;
  DateTime? _askedAt;
  bool _loading = false;
  late final Timer _timer;

  LatLng get _target => LatLng(widget.emergency.lat, widget.emergency.lng);

  /// A route is useful only while the team has not arrived yet.
  bool get _wantsRoute =>
      widget.teamName != null &&
      const ['assigned', 'accepted', 'on_the_way'].contains(widget.emergency.status);

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _load());
  }

  @override
  void didUpdateWidget(IncidentMap old) {
    super.didUpdateWidget(old);
    if (old.emergency.status != widget.emergency.status) _load();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loading) return;
    if (!_wantsRoute) {
      if (_team != null || _route != null) {
        setState(() {
          _team = null;
          _route = null;
        });
      }
      return;
    }
    _loading = true;
    try {
      final people = (await PositionService.fetch())
          .where((p) => p.teamName == widget.teamName)
          .toList()
        ..sort((a, b) => a.isLeader == b.isLeader ? 0 : (a.isLeader ? -1 : 1));
      if (!mounted) return;
      if (people.isEmpty) return;
      final team = LatLng(people.first.lat, people.first.lng);
      setState(() => _team = team);

      // One request, and again only when the team leaves the route.
      final recently =
          _askedAt != null && DateTime.now().difference(_askedAt!).inSeconds < 30;
      final needed = _route == null || _distanceToRoute(team, _route!.points) > 150;
      if (!needed || recently) return;
      _askedAt = DateTime.now();
      final route = await RoutingService.route(team, _target);
      if (mounted) {
        setState(() {
          _route = route;
          _routeError = null;
        });
      }
    } on RoutingException catch (e) {
      if (mounted) setState(() => _routeError = e.message);
    } catch (_) {
      // Keep what is on screen. The next tick tries again.
    } finally {
      _loading = false;
    }
  }

  /// Metres from [p] to the closest part of the line.
  double _distanceToRoute(LatLng p, List<LatLng> line) {
    final scale = cos(p.latitude * pi / 180);
    Point<double> xy(LatLng q) => Point((q.longitude - p.longitude) * 111320 * scale,
        (q.latitude - p.latitude) * 110540);
    var best = double.infinity;
    for (var i = 0; i + 1 < line.length; i++) {
      final a = xy(line[i]);
      final d = xy(line[i + 1]) - a;
      final length = d.x * d.x + d.y * d.y;
      final t = length == 0 ? 0.0 : (-(a.x * d.x + a.y * d.y) / length).clamp(0.0, 1.0);
      best = min(best, Point(a.x + d.x * t, a.y + d.y * t).magnitude);
    }
    return best;
  }

  Marker _pin(LatLng at, IconData icon, Color color) => Marker(
        point: at,
        width: 36,
        height: 36,
        child: Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      );

  String get _summary {
    if (!_wantsRoute) return 'Incident location';
    final route = _route;
    if (route != null) {
      return '${widget.teamName}: ${(route.distanceM / 1000).toStringAsFixed(1)} km · '
          'about ${max(1, (route.durationS / 60).round())} min';
    }
    if (_routeError != null) return _routeError!;
    return _team == null
        ? 'Waiting for the live location of ${widget.teamName}'
        : 'Loading route...';
  }

  @override
  Widget build(BuildContext context) {
    final route = _route;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 300,
            child: FlutterMap(
              // A new key fits the camera again when the route arrives.
              key: ValueKey((route, _team == null)),
              options: MapOptions(
                initialCenter: _target,
                initialZoom: 15,
                initialCameraFit: _team == null
                    ? null
                    : CameraFit.coordinates(
                        coordinates: [_team!, _target, ...?route?.points],
                        padding: const EdgeInsets.all(40),
                        maxZoom: 16,
                      ),
                // No mouse-wheel zoom, so the page still scrolls over the map.
                interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.drag | InteractiveFlag.doubleTapZoom),
              ),
              children: [
                MapService.tileLayer(),
                if (route != null)
                  PolylineLayer(polylines: [
                    Polyline(points: route.points, strokeWidth: 5, color: C.primary),
                  ]),
                MarkerLayer(markers: [
                  _pin(_target, Icons.warning_amber_rounded, C.redSoft),
                  if (_team != null) _pin(_team!, Icons.navigation, C.primary),
                ]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(_summary,
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w700, color: C.text)),
        const Text('© OpenStreetMap contributors',
            style: TextStyle(fontSize: 10, color: C.muted)),
      ],
    );
  }
}