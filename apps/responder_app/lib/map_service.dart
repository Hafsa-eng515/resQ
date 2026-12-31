import 'package:flutter_map/flutter_map.dart';

class MapService {
  static const attribution = '© OpenStreetMap contributors';

  static TileLayer tiles() => TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.resq.responder_app',
      );
}