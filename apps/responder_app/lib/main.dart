import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'auth_gate.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFFF4F6EF),
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  await AppSupabase.init();
  runApp(const ResponderApp());
}

class ResponderApp extends StatelessWidget {
  const ResponderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '$kAppName Responder',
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