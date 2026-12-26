import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../emergency.dart';
import '../supabase_service.dart';
import 'auth_providers.dart';

final emergenciesProvider = StreamProvider<List<Emergency>>((ref) {
  
  ref.watch(currentUserIdProvider);

  final client = AppSupabase.client;
  final controller = StreamController<List<Emergency>>();
  var latest = 0;
  Timer? debounce;

  Future<void> load() async {
    final ticket = ++latest;
    try {
      final rows = await client
          .from('emergencies')
          .select()
          .order('created_at', ascending: false);
      if (ticket != latest || controller.isClosed) return; // a newer reload exists
      controller.add(rows.map((r) => Emergency.fromMap(r)).toList());
    } catch (e, st) {
      if (ticket == latest && !controller.isClosed) controller.addError(e, st);
    }
  }

  void schedule() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 250), load);
  }

  load();

  final channel = client
      .channel('emergencies-changes')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'emergencies',
        callback: (_) => schedule(),
      )
      .subscribe();

  ref.onDispose(() {
    debounce?.cancel();
    client.removeChannel(channel);
    controller.close();
  });

  return controller.stream;
});