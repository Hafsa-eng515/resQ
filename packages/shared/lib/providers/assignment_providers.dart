import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../assignment.dart';
import '../supabase_service.dart';

final assignmentsProvider = StreamProvider<List<Assignment>>((ref) async* {
  final client = AppSupabase.client;

  Future<List<Assignment>> load() async {
    final rows = await client
        .from('assignments')
        .select('*, teams(name, type, station)')
        .order('offered_at', ascending: false)
        .limit(300);
    return rows.map<Assignment>((r) => Assignment.fromMap(r)).toList();
  }

  final ping = StreamController<void>();
  Timer? debounce;
  void schedule() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 300), () {
      if (!ping.isClosed) ping.add(null);
    });
  }

  final channel = client
      .channel('assignments-board')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'assignments',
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