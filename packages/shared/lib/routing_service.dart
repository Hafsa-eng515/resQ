import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class RouteResult {
  final List<LatLng> points;
  final double distanceM;
  final double durationS;
  const RouteResult(this.points, this.distanceM, this.durationS);
}

class RoutingException implements Exception {
  final String message;
  const RoutingException(this.message);
}

class RoutingService {
  static const _key = String.fromEnvironment('ORS_API_KEY');
  static final _url = Uri.parse(
      'https://api.heigit.org/openrouteservice/v2/directions/driving-car/geojson');

  static Future<RouteResult> route(LatLng from, LatLng to) async {
    if (_key.isEmpty) throw const RoutingException('Routing key is missing in env.json.');
    final http.Response response;
    try {
      response = await http
          .post(
            _url,
            headers: {'Authorization': _key, 'Content-Type': 'application/json'},
            body: jsonEncode({
              // OpenRouteService wants longitude first.
              'coordinates': [
                [from.longitude, from.latitude],
                [to.longitude, to.latitude],
              ],
            }),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const RoutingException('No internet. Could not load the route.');
    }
    if (response.statusCode != 200) {
      throw RoutingException('Route not available (error ${response.statusCode}).');
    }

    final feature = (jsonDecode(response.body)['features'] as List).first;
    final summary = feature['properties']['summary'] as Map<String, dynamic>;
    final points = [
      for (final c in feature['geometry']['coordinates'] as List)
        LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    ];
    return RouteResult(points, (summary['distance'] as num?)?.toDouble() ?? 0,
        (summary['duration'] as num?)?.toDouble() ?? 0);
  }
}