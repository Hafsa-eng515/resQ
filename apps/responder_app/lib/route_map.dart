import 'dart:async';
import 'dart:math';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'map_service.dart';
import 'theme.dart';

class RouteMap extends StatefulWidget {
  final double lat;
  final double lng;
  const RouteMap({super.key, required this.lat, required this.lng});

  @override
  State<RouteMap> createState() => _RouteMapState();
}

class _RouteMapState extends State<RouteMap> {
  static const _offRouteM = 150.0;

  LatLng? _me;
  RouteResult? _route;
  String? _error;
  bool _loading = false;
  DateTime? _fetchedAt;
  StreamSubscription<Position>? _positions;

  LatLng get _target => LatLng(widget.lat, widget.lng);

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _positions?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const RoutingException('Turn on GPS to see the route.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const RoutingException('Allow location permission to see the route.');
      }
      final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(timeLimit: Duration(seconds: 20)));
      if (!mounted) return;
      _me = LatLng(position.latitude, position.longitude);
      await _fetch();

      await _positions?.cancel();
      if (!mounted) return;
      _positions = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(distanceFilter: 25),
      ).listen(_onPosition, onError: (_) {});
    } on RoutingException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not get your location.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetch() async {
    _fetchedAt = DateTime.now();
    try {
      final route = await RoutingService.route(_me!, _target);
      if (mounted) {
        setState(() {
          _route = route;
          _error = null;
        });
      }
    } on RoutingException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not read the route.');
    }
  }

  void _onPosition(Position p) {
    if (!mounted) return;
    setState(() => _me = LatLng(p.latitude, p.longitude));
    final route = _route;
    final recently =
        _fetchedAt != null && DateTime.now().difference(_fetchedAt!).inSeconds < 30;
    if (route == null || recently || _distanceToRoute(_me!, route.points) <= _offRouteM) return;
    _fetch();
  }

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

  Marker _marker(LatLng at, IconData icon, Color color) => Marker(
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

  @override
  Widget build(BuildContext context) {
    final route = _route;
    final minutes = route == null ? 0 : max(1, (route.durationS / 60).round());

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (route != null)
            Text('About $minutes min · ${(route.distanceM / 1000).toStringAsFixed(1)} km',
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700, color: C.primary)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 240,
              child: FlutterMap(
                key: ValueKey((route, _me == null)),
                options: MapOptions(
                  initialCenter: _target,
                  initialZoom: 14,
                  initialCameraFit: _me == null
                      ? null
                      : CameraFit.coordinates(
                          coordinates: [_me!, _target, ...?route?.points],
                          padding: const EdgeInsets.all(32),
                          maxZoom: 16,
                        ),
                  interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom),
                ),
                children: [
                  MapService.tiles(),
                  if (route != null)
                    PolylineLayer(polylines: [
                      Polyline(points: route.points, strokeWidth: 5, color: C.primary),
                    ]),
                  MarkerLayer(markers: [
                    _marker(_target, Icons.warning_amber_rounded, C.red),
                    if (_me != null) _marker(_me!, Icons.navigation, C.primary),
                  ]),
                ],
              ),
            ),
          ),
          const Text(MapService.attribution, style: TextStyle(fontSize: 10, color: C.muted)),
          if (_loading)
            const LinearProgressIndicator(color: C.primary)
          else if (_error != null)
            Row(
              children: [
                Expanded(
                  child: Text(_error!, style: const TextStyle(fontSize: 12, color: C.red)),
                ),
                TextButton(onPressed: _start, child: const Text('Retry')),
              ],
            ),
        ],
      ),
    );
  }
}