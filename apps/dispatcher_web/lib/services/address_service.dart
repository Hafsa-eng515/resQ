import 'dart:convert';
import 'package:http/http.dart' as http;

class AddressService {
  static Future<String?> areaName(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '$lat',
        'lon': '$lng',
        'zoom': '16',
        'addressdetails': '1',
        'accept-language': 'en',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final a = (data['address'] as Map<String, dynamic>?) ?? {};

      String? pick(List<String> keys) {
        for (final k in keys) {
          final v = a[k];
          if (v is String && v.trim().isNotEmpty) return v.trim();
        }
        return null;
      }

      final area = pick(['neighbourhood', 'suburb', 'quarter', 'residential', 'hamlet', 'road']);
      final city = pick(['city', 'town', 'village', 'county', 'state_district']);
      final parts = <String>[];
      if (area != null) parts.add(area);
      if (city != null && city != area) parts.add(city);
      if (parts.isNotEmpty) return parts.join(', ');

      final full = data['display_name'] as String?;
      if (full == null || full.isEmpty) return null;
      return full.split(',').take(2).map((s) => s.trim()).join(', ');
    } catch (_) {
      return null;
    }
  }
}