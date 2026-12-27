import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class TeamCandidate {
  final String teamId;
  final String name;
  final String type;
  final String? station;
  final double distanceM;
  final bool matchesType;
  final bool hasLeader;
  final bool leaderOnDuty;
  final int freeMembers;
  final bool onJob;
  final bool isCurrent;

  TeamCandidate.fromMap(Map<String, dynamic> m)
      : teamId = m['team_id'] as String,
        name = m['name'] as String,
        type = m['type'] as String,
        station = m['station'] as String?,
        distanceM = (m['distance_m'] as num).toDouble(),
        matchesType = m['matches_type'] as bool,
        hasLeader = m['has_leader'] as bool,
        leaderOnDuty = m['leader_on_duty'] as bool,
        freeMembers = m['free_members'] as int,
        onJob = m['on_job'] as bool,
        isCurrent = m['is_current'] as bool;

  bool get isReady => leaderOnDuty && freeMembers > 0 && !onJob;

  String? get warning {
    if (onJob) return 'Busy with another emergency';
    if (!leaderOnDuty) return 'Leader is off duty';
    if (freeMembers == 0) return 'No free member';
    return null;
  }
}

class DispatchService {
  static SupabaseClient get _c => AppSupabase.client;

  static Future<List<TeamCandidate>> candidates(String emergencyId) async {
    final rows = await _c.rpc('dispatcher_team_candidates',
        params: {'p_emergency_id': emergencyId}) as List<dynamic>;
    return rows.map((r) => TeamCandidate.fromMap(r as Map<String, dynamic>)).toList();
  }

  /// Returns null on success, or a readable error message.
  static Future<String?> assign(String emergencyId, String teamId, String note) async {
    const messages = {
      'NOT_ALLOWED': 'Only dispatchers can do this.',
      'EMERGENCY_CLOSED': 'This incident is already closed.',
      'NO_LEADER': 'This team has no leader.',
      'SAME_TEAM': 'This team already has the incident.',
      'REASON_REQUIRED': 'Enter a reason for the reassignment.',
    };
    try {
      await _c.rpc('dispatcher_assign_team',
          params: {'p_emergency_id': emergencyId, 'p_team_id': teamId, 'p_note': note});
      return null;
    } on PostgrestException catch (e) {
      for (final m in messages.entries) {
        if (e.message.contains(m.key)) return m.value;
      }
      return 'Could not assign the team. Please try again.';
    } catch (_) {
      return 'Network error. Check your internet and try again.';
    }
  }
}