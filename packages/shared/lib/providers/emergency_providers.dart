import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../emergency.dart';
import '../supabase_service.dart';

/// Loads all emergencies and reloads whenever the table changes (Realtime).
final emergenciesProvider = StreamProvider<List<Emergency>>((ref) {
  final client = AppSupabase.client;
  final controller = StreamController<List<Emergency>>();

  Future<void> load() async {
    try {
      final rows = await client
          .from('emergencies')
          .select()
          .order('created_at', ascending: false);
      if (!controller.isClosed) {
        controller.add(rows.map((r) => Emergency.fromMap(r)).toList());
      }
    } catch (e, st) {
      if (!controller.isClosed) controller.addError(e, st);
    }
  }

  load();

  final channel = client
      .channel('emergencies-changes')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'emergencies',
        callback: (_) => load(),
      )
      .subscribe();

  ref.onDispose(() {
    client.removeChannel(channel);
    controller.close();
  });

  return controller.stream;
});