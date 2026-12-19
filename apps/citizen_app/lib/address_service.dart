import 'dart:convert';
import 'package:http/http.dart' as http;

/// Turns coordinates into a short place name using OpenStreetMap Nominatim.
/// Returns null on any failure, so sending an SOS is never blocked.
class AddressService {
  static Future<String?> lookup(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '$lat',
        'lon': '$lng',
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'en',
      });
      final res = await http
          .get(uri, headers: {'User-Agent': 'ResQ-FYP/1.0 (student project)'})
          .timeout(const Duration(seconds: 3));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final a = (data['address'] as Map<String, dynamic>?) ?? {};

      String? pick(List<String> keys) {
        for (final k in keys) {
          final v = a[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
        return null;
      }

      final parts = <String>[];
      for (final p in [
        pick(['road', 'pedestrian', 'footway']),
        pick(['neighbourhood', 'suburb', 'quarter', 'residential']),
        pick(['city', 'town', 'village', 'county']),
      ]) {
        if (p != null && !parts.contains(p)) parts.add(p);
      }
      if (parts.isNotEmpty) return parts.join(', ');

      // Fallback: first parts of the full name
      final full = data['display_name'] as String?;
      if (full == null || full.isEmpty) return null;
      return full.split(',').take(3).map((s) => s.trim()).join(', ');
    } catch (_) {
      return null;
    }
  }
}