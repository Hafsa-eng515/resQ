import 'supabase_service.dart';

class ResponderPosition {
  final String userId;
  final String name;
  final String teamName;
  final String teamType;
  final bool isLeader;
  final String dutyStatus;
  final double lat;
  final double lng;
  final DateTime updatedAt;

  ResponderPosition.fromMap(Map<String, dynamic> m)
      : userId = m['user_id'] as String,
        name = m['full_name'] as String,
        teamName = m['team_name'] as String,
        teamType = m['team_type'] as String,
        isLeader = m['is_leader'] as bool,
        dutyStatus = m['duty_status'] as String,
        lat = (m['lat'] as num).toDouble(),
        lng = (m['lng'] as num).toDouble(),
        updatedAt = DateTime.parse(m['updated_at'] as String);
}

class PositionService {
  static Future<List<ResponderPosition>> fetch() async {
    final rows = await AppSupabase.client.rpc('dispatcher_responder_positions') as List<dynamic>;
    return rows.map((r) => ResponderPosition.fromMap(r as Map<String, dynamic>)).toList();
  }
}