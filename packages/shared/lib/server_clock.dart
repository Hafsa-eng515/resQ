import 'supabase_service.dart';

class ServerClock {
  static Duration _offset = Duration.zero;

  static Duration get offset => _offset;

  static DateTime now() => DateTime.now().add(_offset);

  static Future<void> sync() async {
    try {
      final before = DateTime.now();
      final res = await AppSupabase.client.rpc('server_time');
      final after = DateTime.now();
      final server = DateTime.parse(res as String);
      final middle = before.add(after.difference(before) ~/ 2);
      _offset = server.difference(middle);
    } catch (_) {
      
    }
  }
}