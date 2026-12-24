import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../supabase_service.dart';
import '../team.dart';

const _teamSelect =
    '*, team_members(user_id, is_leader, designation, duty_status, current_lat, '
    'current_lng, location_updated_at, profiles(full_name, phone))';

final teamBoardProvider = StreamProvider<List<Team>>((ref) async* {
  final client = AppSupabase.client;

  Future<List<Team>> load() async {
    final rows = await client.from('teams').select(_teamSelect).order('name');
    return rows.map<Team>((r) => Team.fromMap(r)).toList();
  }

  final ping = StreamController<void>();
  Timer? debounce;
  void schedule() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 400), () {
      if (!ping.isClosed) ping.add(null);
    });
  }

  final channel = client
      .channel('team-board')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'team_members',
        callback: (_) => schedule(),
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'teams',
        callback: (_) => schedule(),
      )
      .subscribe();

  ref.onDispose(() {
    debounce?.cancel();
    ping.close();
    client.removeChannel(channel);
  });

  yield await load();
  await for (final _ in ping.stream) {
    yield await load();
  }
});