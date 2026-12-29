import 'package:supabase_flutter/supabase_flutter.dart';
import 'assignment.dart';
import 'emergency.dart';
import 'supabase_service.dart';

class ResponderJob {
  final Assignment assignment;
  final Emergency emergency;

  final String? myStatus;

  final String memberState;

  const ResponderJob(this.assignment, this.emergency, {this.myStatus, this.memberState = ''});
}

class RosterMember {
  final String id;
  final String name;
  final String dutyStatus;
  final String? response;

  RosterMember.fromMap(Map<String, dynamic> m)
      : id = m['member_id'] as String,
        name = m['full_name'] as String,
        dutyStatus = m['duty_status'] as String,
        response = m['response'] as String?;

  bool get isFree => dutyStatus == 'on_duty';
}

class OfferService {
  static SupabaseClient get _c => AppSupabase.client;

  /// Row Level Security returns only the rows this user may see.
  static Future<List<ResponderJob>> fetch() async {
    final uid = _c.auth.currentUser?.id;
    final rows = await _c
        .from('assignments')
        .select('*, teams(name, type, station), emergencies(*), '
            'assignment_members(member_id, status)')
        .inFilter('status', [AssignmentStatus.offered, AssignmentStatus.accepted])
        .order('offered_at', ascending: false);
    final jobs = <ResponderJob>[];
    for (final r in rows) {
      if (r['emergencies'] == null) continue;
      final members = (r['assignment_members'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>();
      final mine = members.where((m) => m['member_id'] == uid).firstOrNull;
      final myStatus = mine?['status'] as String?;
      if (myStatus == 'declined') continue;
      jobs.add(ResponderJob(
        Assignment.fromMap(r),
        Emergency.fromMap(r['emergencies'] as Map<String, dynamic>),
        myStatus: myStatus,
        memberState: members.map((m) => '${m['member_id']}:${m['status']}').join(','),
      ));
    }
    return jobs;
  }

  /// Calls [onChange] on new or changed assignments. Returns a stop function.
  static void Function() watch(void Function() onChange) {
    final channel = _c
        .channel('responder-jobs')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'assignments',
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'assignment_members',
          callback: (_) => onChange(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'emergencies',
          callback: (_) => onChange(),
        )
        .subscribe((status, _) {
      if (status == RealtimeSubscribeStatus.subscribed) onChange();
    });
    return () => _c.removeChannel(channel);
  }

  static Future<List<RosterMember>> roster(String assignmentId) async {
    final rows = await _c.rpc('leader_team_roster',
        params: {'p_assignment_id': assignmentId}) as List<dynamic>;
    return rows.map((r) => RosterMember.fromMap(r as Map<String, dynamic>)).toList();
  }

  static Future<String?> sendMembers(String assignmentId, List<String> memberIds) =>
      _action('leader_send_members',
          {'p_assignment_id': assignmentId, 'p_member_ids': memberIds});

  static Future<String?> memberRespond(String assignmentId, {required bool accept}) =>
      _action('member_respond', {'p_assignment_id': assignmentId, 'p_accept': accept});

  static Future<String?> updateStatus(String assignmentId, String status) =>
      _action('responder_update_status',
          {'p_assignment_id': assignmentId, 'p_status': status});

  static Future<String?> _action(String name, Map<String, dynamic> params) async {
    try {
      await _c.rpc(name, params: params);
      return null;
    } on PostgrestException catch (e) {
      if (e.message.contains('MEMBER_NOT_FREE')) return 'A selected member is no longer free.';
      if (e.message.contains('ASSIGNMENT_CLOSED')) return 'This assignment is no longer active.';
      if (e.message.contains('ALREADY_ANSWERED')) return 'You already answered.';
      if (e.message.contains('INVALID_TRANSITION')) return 'The status has already changed.';
      return 'Could not complete the action. Try again.';
    } catch (_) {
      return 'Network error. Check your internet and try again.';
    }
  }

  /// Returns null on success, or a readable error message.
  static Future<String?> respond(String assignmentId, {required bool accept, String? reason}) async {
    const messages = {
      'OFFER_EXPIRED': 'Time is up. The offer moved to another team.',
      'OFFER_CLOSED': 'This offer is no longer open.',
      'EMERGENCY_CLOSED': 'This incident is already closed.',
      'REASON_REQUIRED': 'Please write a reason.',
      'CANNOT_REJECT_MANUAL': 'A dispatcher assignment cannot be rejected.',
      'NOT_ALLOWED': 'Only the team leader can answer.',
    };
    try {
      await _c.rpc('leader_respond_offer', params: {
        'p_assignment_id': assignmentId,
        'p_accept': accept,
        'p_reason': reason,
      });
      return null;
    } on PostgrestException catch (e) {
      for (final m in messages.entries) {
        if (e.message.contains(m.key)) return m.value;
      }
      return 'Could not send your answer. Try again.';
    } catch (_) {
      return 'Network error. Check your internet and try again.';
    }
  }
}