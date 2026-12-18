import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import '../widgets/common.dart';

class ComingSoonPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String phase;
  final String note;
  const ComingSoonPage({
    super.key,
    required this.icon,
    required this.title,
    required this.phase,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FadeSlideIn(
        child: SizedBox(
          width: 420,
          child: Panel(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: C.red.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: C.red, size: 28),
                ),
                const SizedBox(height: 16),
                Text(title, style: heading(24)),
                const SizedBox(height: 8),
                Pill('Planned for $phase', C.amber),
                const SizedBox(height: 14),
                Text(note,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: C.muted, height: 1.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
