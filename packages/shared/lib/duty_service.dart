import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';
import 'team.dart';

class DutyInfo {
  final String status;
  final bool isLeader;
  final String teamName;

  const DutyInfo({required this.status, required this.isLeader, required this.teamName});

  bool get isOnDuty => status == DutyStatus.onDuty;
  bool get isBusy => status == DutyStatus.busy;
}

class DutyService {
  static SupabaseClient get _c => AppSupabase.client;

  /// Returns null when the account is not linked to a team.
  static Future<DutyInfo?> fetch(String uid) async {
    final row = await _c
        .from('team_members')
        .select('duty_status, is_leader, teams(name)')
        .eq('user_id', uid)
        .maybeSingle();
    if (row == null) return null;
    final team = row['teams'] as Map<String, dynamic>?;
    return DutyInfo(
      status: row['duty_status'] as String,
      isLeader: row['is_leader'] as bool,
      teamName: team?['name'] as String? ?? 'Your team',
    );
  }

  /// Switches between on_duty and off_duty. A busy row is never touched.
  static Future<void> setOnDuty(String uid, bool onDuty) async {
    final rows = await _c
        .from('team_members')
        .update({'duty_status': onDuty ? DutyStatus.onDuty : DutyStatus.offDuty})
        .eq('user_id', uid)
        .neq('duty_status', DutyStatus.busy)
        .select('user_id');
    if (rows.isEmpty) throw StateError('Duty status was not changed');
  }

  static void Function() watch(String uid, void Function() onChange) {
    final channel = _c
        .channel('duty-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'team_members',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: uid,
          ),
          callback: (_) => onChange(),
        )
        .subscribe((status, _) {
      if (status == RealtimeSubscribeStatus.subscribed) onChange();
    });
    return () => _c.removeChannel(channel);
  }
}