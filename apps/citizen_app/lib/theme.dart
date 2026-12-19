import 'package:material_ui/material_ui.dart';

const kAppName = 'ResQ'; 

class C {
  static const bg = Color(0xFF0B1220);
  static const panel = Color(0xFF121A2B);
  static const panel2 = Color(0xFF0E1626);
  static const border = Color(0xFF1F2A40);
  static const border2 = Color(0xFF2E3D5C);
  static const text = Color(0xFFE6EBF5);
  static const body = Color(0xFFB7C2D6);
  static const muted = Color(0xFF93A0B8);
  static const red = Color(0xFFFF5A4E);
  static const green = Color(0xFF34D399);
}

Color typeColor(String t) {
  switch (t) {
    case 'fire':
      return const Color(0xFFFF6B4A);
    case 'accident':
      return const Color(0xFFB79BFF);
    case 'flood':
      return const Color(0xFF2DD4BF);
    case 'medical':
      return const Color(0xFF5BA8FF);
    default:
      return Colors.white;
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