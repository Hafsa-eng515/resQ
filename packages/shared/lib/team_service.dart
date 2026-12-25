import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Error with a message that is safe to show to the dispatcher.
class TeamServiceException implements Exception {
  final String message;
  const TeamServiceException(this.message);

  @override
  String toString() => message;
}

class TeamService {
  static SupabaseClient get _c => AppSupabase.client;

  static const _messages = <String, String>{
    'NOT_ALLOWED': 'Only dispatchers can do this.',
    'NAME_REQUIRED': 'Please enter a name.',
    'NAME_TAKEN': 'A team with this name already exists.',
    'BAD_TYPE': 'Choose a team type.',
    'BAD_LOCATION': 'Tap the map to set the station location.',
    'TEAM_NOT_FOUND': 'This team no longer exists.',
    'TEAM_HAS_ACTIVE_ASSIGNMENT':
        'This team is working on an emergency right now. Try again after it is resolved.',
    'MEMBER_NOT_FOUND': 'This responder no longer exists.',
    'MEMBER_NOT_IN_TEAM': 'This responder is not in this team.',
    'LEADER_CANNOT_MOVE': 'A team leader cannot be moved. Make someone else the leader first.',
    'MEMBER_IN_ASSIGNMENT': 'This responder is on an assignment right now.',
    'Could not find the function':
        'The database update for this step is missing. Run the 6A-3 SQL first.',
  };

  static String _friendly(String raw) {
    for (final e in _messages.entries) {
      if (raw.contains(e.key)) return e.value;
    }
    return 'Something went wrong. Please try again.';
  }

  static String _fromFunction(FunctionException e) {
    final d = e.details;
    if (d is Map && d['error'] is String) return d['error'] as String;
    if (e.status == 401) return 'Your session has expired. Please sign in again.';
    if (e.status == 404) return 'The create-responder function is not deployed yet.';
    return 'Could not create the responder. Please try again.';
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (e) {
      throw TeamServiceException(_friendly(e.message));
    } on FunctionException catch (e) {
      throw TeamServiceException(_fromFunction(e));
    } on TeamServiceException {
      rethrow;
    } catch (_) {
      throw const TeamServiceException(
          'Could not reach the server. Check your internet and try again.');
    }
  }

  /// Times are passed as "HH:mm".
  static Future<String> createTeam({
    required String name,
    required String type,
    required String station,
    required String shiftStart,
    required String shiftEnd,
    required double lat,
    required double lng,
  }) {
    return _guard(() async {
      final id = await _c.rpc('dispatcher_create_team', params: {
        'p_name': name,
        'p_type': type,
        'p_station': station,
        'p_shift_start': '$shiftStart:00',
        'p_shift_end': '$shiftEnd:00',
        'p_base_lat': lat,
        'p_base_lng': lng,
      });
      return id as String;
    });
  }

  static Future<void> updateTeam({
    required String teamId,
    required String name,
    required String type,
    required String station,
    required String shiftStart,
    required String shiftEnd,
    required double lat,
    required double lng,
  }) {
    return _guard(() async {
      await _c.rpc('dispatcher_update_team', params: {
        'p_team_id': teamId,
        'p_name': name,
        'p_type': type,
        'p_station': station,
        'p_shift_start': '$shiftStart:00',
        'p_shift_end': '$shiftEnd:00',
        'p_base_lat': lat,
        'p_base_lng': lng,
      });
    });
  }

  static Future<void> updateMember({
    required String userId,
    required String fullName,
    required String designation,
  }) {
    return _guard(() async {
      await _c.rpc('dispatcher_update_member', params: {
        'p_user_id': userId,
        'p_full_name': fullName,
        'p_designation': designation,
      });
    });
  }

  static Future<void> setLeader(String teamId, String userId) {
    return _guard(() async {
      await _c.rpc('dispatcher_set_leader', params: {
        'p_team_id': teamId,
        'p_user_id': userId,
      });
    });
  }

  static Future<void> moveMember(String userId, String toTeamId) {
    return _guard(() async {
      await _c.rpc('dispatcher_move_member', params: {
        'p_user_id': userId,
        'p_to_team_id': toTeamId,
      });
    });
  }

  static Future<void> setMemberDuty(String userId, bool onDuty) {
    return _guard(() async {
      await _c.rpc('dispatcher_set_member_duty', params: {
        'p_user_id': userId,
        'p_on_duty': onDuty,
      });
    });
  }

  static Future<void> createResponder({
    required String email,
    required String password,
    required String fullName,
    required String teamId,
    required bool isLeader,
    required String designation,
  }) {
    return _guard(() async {
      await _c.functions.invoke('create-responder', body: {
        'email': email,
        'password': password,
        'full_name': fullName,
        'team_id': teamId,
        'role': isLeader ? 'leader' : 'member',
        'designation': designation,
      });
    });
  }
}