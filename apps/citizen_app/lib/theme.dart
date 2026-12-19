import 'package:material_ui/material_ui.dart';

const kAppName = 'ResQ'; 

class C {
  static const bg = Color(0xFFF4F6EF);
  static const panel = Color(0xFFFFFFFF);
  static const panel2 = Color(0xFFF7F9F3);
  static const border = Color(0xFFE1E6DA);
  static const border2 = Color(0xFFC9D2C2);
  static const text = Color(0xFF14261E);
  static const body = Color(0xFF3F4F46);
  static const muted = Color(0xFF66756B);
  static const primary = Color(0xFF14432F);
  static const primarySoft = Color(0xFFE3EFE6);
  static const red = Color(0xFFD64535);
  static const green = Color(0xFF2E7D55);
}

Color typeColor(String t) {
  switch (t) {
    case 'fire':
      return const Color(0xFFD9480F);
    case 'accident':
      return const Color(0xFF7C4DDB);
    case 'flood':
      return const Color(0xFF0E8F83);
    case 'medical':
      return const Color(0xFF1D6FD1);
    default:
      return C.muted;
  }
}

IconData typeIcon(String t) {
  switch (t) {
    case 'fire':
      return Icons.local_fire_department;
    case 'accident':
      return Icons.car_crash;
    case 'flood':
      return Icons.water_drop;
    case 'medical':
      return Icons.medical_services;
    default:
      return Icons.warning_amber_rounded;
  }
}

String typeLabel(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);