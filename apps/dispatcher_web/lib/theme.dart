import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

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
  static const redSoft = Color(0xFFFF8B80);
  static const green = Color(0xFF34D399);
  static const amber = Color(0xFFFFB020);
  static const blue = Color(0xFF5BA8FF);
}

TextStyle heading(double size, {Color color = C.text}) => GoogleFonts.spaceGrotesk(
    fontSize: size, fontWeight: FontWeight.w700, color: color, letterSpacing: -0.3);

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

bool isActive(String s) => s != 'resolved' && s != 'cancelled';
bool needsAttention(String s) => s == 'new' || s == 'pending' || s == 'unassigned';
int attentionRank(String s) => s == 'unassigned' ? 0 : (s == 'new' || s == 'pending') ? 1 : 2;

String statusLabel(String s) {
  switch (s) {
    case 'new':
    case 'pending':
      return 'New';
    case 'unassigned':
      return 'Unassigned';
    case 'assigned':
      return 'Assigned';
    case 'accepted':
      return 'Accepted';
    case 'on_the_way':
      return 'On the way';
    case 'arrived':
      return 'Arrived';
    case 'resolved':
      return 'Resolved';
    case 'cancelled':
      return 'Cancelled';
    default:
      return s;
  }
}

Color statusColor(String s) {
  switch (s) {
    case 'new':
    case 'pending':
    case 'unassigned':
      return C.redSoft;
    case 'assigned':
      return const Color(0xFFFFC24D);
    case 'accepted':
    case 'on_the_way':
    case 'arrived':
      return const Color(0xFF8DC1FF);
    default:
      return C.green;
  }
}

int priorityRank(String p) {
  switch (p) {
    case 'critical':
      return 0;
    case 'high':
      return 1;
    case 'medium':
      return 2;
    default:
      return 3;
  }
}

String priorityLabel(String p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1);

Color priorityColor(String p) {
  switch (p) {
    case 'critical':
      return C.redSoft;
    case 'high':
      return const Color(0xFFFFC24D);
    case 'medium':
      return const Color(0xFF8DC1FF);
    default:
      return C.green;
  }
}

String incidentCode(String id) => '#${id.substring(0, 4).toUpperCase()}';

String timeAgo(DateTime t) {
  final d = DateTime.now().difference(t.toLocal());
  if (d.inSeconds < 60) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

String waitText(DateTime t) {
  final m = DateTime.now().difference(t.toLocal()).inMinutes;
  return m < 1 ? 'Under 1 min' : '$m min';
}

String clockText(DateTime t) {
  final l = t.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.hour)}:${two(l.minute)}';
}
