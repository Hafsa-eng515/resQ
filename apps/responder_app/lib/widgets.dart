import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'theme.dart';

/// Staggered fade + slide up, driven by one controller.
class Stagger extends StatelessWidget {
  final Animation<double> parent;
  final double begin;
  final Widget child;
  const Stagger({super.key, required this.parent, required this.begin, required this.child});

  @override
  Widget build(BuildContext context) {
    final a = parent.drive(CurveTween(
      curve: Interval(begin, math.min(1.0, begin + 0.5), curve: Curves.easeOutCubic),
    ));
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(a),
        child: child,
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const PrimaryButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: C.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: C.primary.withValues(alpha: busy ? 0.75 : 0.35),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: busy
              ? const SizedBox(
                  key: ValueKey('busy'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                )
              : Row(
                  key: const ValueKey('idle'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 18),
                  ],
                ),
        ),
      ),
    );
  }
}

class RingsCard extends StatefulWidget {
  final Color bg;
  final Color ring;
  final double cx; 
  final double height;
  final Widget center;
  final Widget? overlay;
  const RingsCard({
    super.key,
    required this.bg,
    required this.ring,
    required this.cx,
    required this.height,
    required this.center,
    this.overlay,
  });

  @override
  State<RingsCard> createState() => _RingsCardState();
}

class _RingsCardState extends State<RingsCard> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: widget.height,
        width: double.infinity,
        color: widget.bg,
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(
                  painter: _RingsPainter(_c.value, widget.ring, widget.cx),
                ),
              ),
            ),
            Align(alignment: Alignment(widget.cx * 2 - 1, 0), child: widget.center),
            if (widget.overlay != null)
              Positioned(left: 18, right: 18, bottom: 16, child: widget.overlay!),
          ],
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  final double t;
  final Color color;
  final double cx;
  _RingsPainter(this.t, this.color, this.cx);

  static const _dots = [Offset(-1.15, -0.35), Offset(0.95, 0.38), Offset(-0.45, 0.62)];

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * cx, size.height * 0.5);
    final maxR = size.height * 0.95;

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color.withValues(alpha: 0.16);
    for (var i = 1; i <= 4; i++) {
      canvas.drawCircle(c, maxR * i / 4, ring);
    }

    for (var k = 0; k < 2; k++) {
      final p = (t * 2 + k / 2) % 1.0;
      final pulse = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: 0.5 * (1 - p));
      canvas.drawCircle(c, 14 + (maxR - 14) * p, pulse);
    }

    for (var i = 0; i < _dots.length; i++) {
      final pos = c + Offset(_dots[i].dx * size.height * 0.5, _dots[i].dy * size.height * 0.5);
      final blink = 0.5 + 0.5 * math.sin((t * 3 + i * 0.3) * 2 * math.pi);
      canvas.drawCircle(pos, 3.5, Paint()..color = color.withValues(alpha: 0.35 + 0.5 * blink));
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t;
}