import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';
import '../providers.dart';
import '../theme.dart';

/// Fades and slides a child in. Use `index` to stagger lists.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    final ms = 60 * widget.index.clamp(0, 10);
    Future.delayed(Duration(milliseconds: ms), () {
      if (mounted) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _show ? 1 : 0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: _show ? Offset.zero : const Offset(0, 0.06),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Number that counts up from 0 and animates when the value changes.
class CountUp extends StatelessWidget {
  final int value;
  final TextStyle style;
  const CountUp({super.key, required this.value, required this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('${v.round()}', style: style),
    );
  }
}

/// Expanding ring behind a child (used for live dots and urgent map pins).
class PulseRing extends StatefulWidget {
  final Color color;
  final double size;
  final Widget child;
  const PulseRing({super.key, required this.color, required this.size, required this.child});

  @override
  State<PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<PulseRing> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).disableAnimations) return widget.child;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: _c,
          builder: (_, _) {
            final t = _c.value;
            final s = widget.size * (1 + 1.4 * t);
            return Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.color.withValues(alpha: 0.45 * (1 - t)),
              ),
            );
          },
        ),
        widget.child,
      ],
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color color;
  const Pill(this.text, this.color, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: C.panel,
        border: Border.all(color: C.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

/// Soft tinted square with a coloured icon (Figma style).
class TypeTile extends StatelessWidget {
  final String type;
  final double size;
  const TypeTile(this.type, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final color = typeColor(type);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(typeIcon(type), color: color, size: size * 0.55),
    );
  }
}

/// Card that lifts on hover. `flat: true` gives a table-row style.
class HoverCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final Color accent;
  final bool flat;
  final EdgeInsets padding;
  final double radius;
  const HoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.accent = C.primary,
    this.flat = false,
    this.padding = const EdgeInsets.all(14),
    this.radius = 14,
  });

  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _h = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final Color bg = w.selected
        ? C.primarySoft
        : _h
            ? (w.flat ? const Color(0xFFF1F5EC) : C.panel)
            : (w.flat ? Colors.transparent : C.panel);
    return MouseRegion(
      cursor: w.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _h = true),
      onExit: (_) => setState(() => _h = false),
      child: GestureDetector(
        onTap: w.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, (_h && !w.flat) ? -2 : 0, 0),
          padding: w.padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(w.radius),
            border: w.flat
                ? null
                : Border.all(
                    color: w.selected ? w.accent : (_h ? C.border2 : C.border),
                    width: w.selected ? 1.5 : 1),
            boxShadow: (_h && !w.flat)
                ? const [BoxShadow(color: Color(0x2214261E), blurRadius: 18, offset: Offset(0, 8))]
                : const [],
          ),
          child: w.child,
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String label;
  final int value;
  final String caption;
  final IconData icon;
  final Color color;
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: C.muted, fontSize: 13)),
                const SizedBox(height: 6),
                CountUp(value: value, style: heading(34)),
                const SizedBox(height: 2),
                Text(caption, style: const TextStyle(color: C.muted, fontSize: 12)),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
        ],
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  const PageHeader({super.key, required this.title, required this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: heading(32)),
              const SizedBox(height: 6),
              Text(subtitle, style: const TextStyle(color: C.muted, fontSize: 14)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Loads emergencies (realtime) and hands `all` and sorted `active` lists to the page.
class EmergenciesBuilder extends ConsumerWidget {
  final Widget Function(BuildContext context, List<Emergency> all, List<Emergency> active)
      builder;
  const EmergenciesBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(emergenciesProvider);
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) =>
          Center(child: Text('Error: $e', style: const TextStyle(color: C.text))),
      data: (all) => builder(context, all, activeSorted(all)),
    );
  }
}