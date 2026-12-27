import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart' show ServerClock;
const kAppName = 'ResQ'; 

class C {
  // Page and surfaces
  static const bg = Color(0xFFF4F6EF);
  static const panel = Color(0xFFFFFFFF);
  static const panel2 = Color(0xFFF7F9F3);
  static const border = Color(0xFFE1E6DA);
  static const border2 = Color(0xFFC9D2C2);

  // Text
  static const text = Color(0xFF14261E);
  static const body = Color(0xFF3F4F46);
  static const muted = Color(0xFF66756B);

  // Brand (dark green)
  static const primary = Color(0xFF14432F);
  static const primarySoft = Color(0xFFE3EFE6);

  // Sidebar
  static const side = Color(0xFF123D2B);
  static const sideActive = Color(0xFF225E43);
  static const sideText = Color(0xFFFFFFFF);
  static const sideMuted = Color(0xFFA9C4B5);

  // Signal colours (dark enough to read as text on light backgrounds)
  static const red = Color(0xFFD64535); // emergency / urgent buttons
  static const redSoft = Color(0xFFB93A2E); // critical text
  static const green = Color(0xFF2E7D55);
  static const amber = Color(0xFFB86E00);
  static const blue = Color(0xFF2563A8);
}

TextStyle heading(double size, {Color color = C.text}) => GoogleFonts.inter(
    fontSize: size, fontWeight: FontWeight.w700, color: color, letterSpacing: -0.5);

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
      return C.amber;
    case 'accepted':
    case 'on_the_way':
    case 'arrived':
      return C.blue;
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
      return C.amber;
    case 'medium':
      return C.blue;
    default:
      return C.green;
  }
}

String incidentCode(String id) => '#${id.substring(0, 4).toUpperCase()}';

String timeAgo(DateTime t) {
  final d = ServerClock.now().difference(t.toLocal()); 
  if (d.inSeconds < 60) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

String waitText(DateTime t) {
  final m = ServerClock.now().difference(t.toLocal()).inMinutes;
  if (m < 1) return 'Under 1 min';
  if (m < 60) return '$m min';
  return '${m ~/ 60} h ${m % 60} min';
}

String clockText(DateTime t) {
  final l = t.toLocal();
  final hour = l.hour % 12 == 0 ? 12 : l.hour % 12;
  final minute = l.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${l.hour < 12 ? 'AM' : 'PM'}';
}

bool awaitingTeam(String s) => s == 'new' || s == 'pending' || s == 'unassigned' || s == 'assigned';