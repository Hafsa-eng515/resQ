import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import 'auth_gate.dart';
import 'theme.dart';
import 'dart:async';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppSupabase.init();
  await ServerClock.sync();
  Timer.periodic(const Duration(minutes: 5), (_) => ServerClock.sync());
  runApp(const ProviderScope(child: ResqControlApp()));
}

class ResqControlApp extends StatelessWidget {
  const ResqControlApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '$kAppName Control',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,
        scaffoldBackgroundColor: C.bg,
        colorScheme: const ColorScheme.light(primary: C.primary, surface: C.panel),
      ),
      home: const AuthGate(),
    );
  }
}