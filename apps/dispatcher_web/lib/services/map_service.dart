import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

/// Map provider sits behind this class so it can be swapped later.
class MapService {
  static const defaultCenter = LatLng(33.77, 72.75);
  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const userAgent = 'com.yourteam.dispatcher_web';

  // OSM public tiles: development only.
  static TileLayer tileLayer() => TileLayer(
        urlTemplate: tileUrl,
        userAgentPackageName: userAgent,
        tileBuilder: darkModeTileBuilder,
      );
}
