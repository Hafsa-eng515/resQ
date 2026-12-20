import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import '../theme.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> with TickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..forward();
  late final AnimationController _radar =
      AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();

  @override
  void dispose() {
    _enter.dispose();
    _radar.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    final pass = _password.text;
    if (email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Enter your work email and password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppAuth.signInWithEmail(email, pass);
    if (!mounted) return; // on success the AuthGate swaps this page out
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  /// Staggered fade + slide up.
  Widget _in(double begin, Widget child) {
    final a = _enter.drive(CurveTween(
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 900;
          return Row(
            children: [
              Expanded(child: _formSide()),
              if (wide) Expanded(child: _heroSide()),
            ],
          );
        },
      ),
    );
  }

  // ---------------- Left: form ----------------
  Widget _formSide() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _in(
                0.0,
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: C.primary,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(Icons.add, color: C.bg, size: 26),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(kAppName, style: heading(22)),
                        const Text('DISPATCH',
                            style: TextStyle(
                                fontSize: 10, letterSpacing: 1.4, color: C.muted)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 34),
              _in(0.1, Text('Dispatcher sign-in', style: heading(32))),
              const SizedBox(height: 8),
              _in(
                0.15,
                const Text(
                  'Use your staff account to access the emergency response workspace.',
                  style: TextStyle(color: C.muted, fontSize: 14, height: 1.4),
                ),
              ),
              const SizedBox(height: 26),
              _in(
                0.25,
                _field(
                  label: 'Work email',
                  controller: _email,
                  hint: 'name@example.com',
                  keyboard: TextInputType.emailAddress,
                  autofill: const [AutofillHints.username],
                ),
              ),
              const SizedBox(height: 16),
              _in(
                0.32,
                _field(
                  label: 'Password',
                  controller: _password,
                  hint: 'Enter your password',
                  obscure: _hide,
                  autofill: const [AutofillHints.password],
                  suffix: IconButton(
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Icon(
                      _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 20,
                      color: C.muted,
                    ),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ask your control room administrator to reset your password.'),
                    ),
                  ),
                  child: const Text('Forgot password?',
                      style: TextStyle(color: C.primary, fontWeight: FontWeight.w600)),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: _error == null
                    ? const SizedBox(width: double.infinity)
                    : Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: C.red.withValues(alpha: 0.10),
                          border: Border.all(color: C.red.withValues(alpha: 0.45)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: C.red, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(_error!,
                                  style: const TextStyle(color: C.redSoft, fontSize: 13)),
                            ),
                          ],
                        ),
                      ),
              ),
              _in(
                0.4,
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: C.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: C.primary.withValues(alpha: 0.7),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _busy
                          ? const SizedBox(
                              key: ValueKey('busy'),
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white),
                            )
                          : const Row(
                              key: ValueKey('idle'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Sign in to dispatch',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600, fontSize: 15)),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 18),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              _in(
                0.5,
                const Row(
                  children: [
                    Icon(Icons.lock_outline, size: 14, color: C.muted),
                    SizedBox(width: 6),
                    Text('Authorized dispatch staff only.',
                        style: TextStyle(color: C.muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboard,
    List<String>? autofill,
    ValueChanged<String>? onSubmitted,
  }) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboard,
          autofillHints: autofill,
          onSubmitted: onSubmitted,
          enabled: !_busy,
          style: const TextStyle(color: C.text, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: C.muted),
            filled: true,
            fillColor: C.panel,
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: border(C.border),
            enabledBorder: border(C.border),
            focusedBorder: border(C.primary, 1.6),
          ),
        ),
      ],
    );
  }

  // ---------------- Right: animated hero ----------------
  Widget _heroSide() {
    return Container(
      color: C.side,
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 170),
              child: AnimatedBuilder(
                animation: _radar,
                builder: (_, _) => CustomPaint(
                  painter: _RadarPainter(_radar.value),
                  child: Center(
                    child: Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD5EBDC),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFD5EBDC).withValues(
                                alpha: 0.25 + 0.15 * math.sin(_radar.value * 2 * math.pi * 4)),
                            blurRadius: 40,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.add, size: 44, color: C.primary),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 52,
            right: 52,
            bottom: 48,
            child: _in(
              0.45,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${kAppName.toUpperCase()} DISPATCH  /  CONTROL ROOM',
                      style: const TextStyle(
                          fontSize: 11, letterSpacing: 1.4, color: C.sideMuted)),
                  const SizedBox(height: 14),
                  Text('Every minute\nmatters.',
                      style: heading(46, color: Colors.white).copyWith(height: 1.05)),
                  const SizedBox(height: 14),
                  const Text(
                    'Monitor emergencies, route the right team, and follow every response from intake to resolution.',
                    style: TextStyle(color: C.sideMuted, fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Radar: static rings, expanding pulse rings, rotating sweep and blinking dots.
class _RadarPainter extends CustomPainter {
  final double t; // 0..1, loops every 8 seconds
  _RadarPainter(this.t);

  static const _mint = Color(0xFFD5EBDC);
  static const _dots = [
    Offset(-0.55, -0.22),
    Offset(0.52, -0.38),
    Offset(0.82, -0.40),
    Offset(-0.78, 0.30),
    Offset(0.30, 0.62),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.shortestSide * 0.46;

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x22FFFFFF);
    for (var i = 1; i <= 6; i++) {
      canvas.drawCircle(c, maxR * i / 6, ring);
    }
    canvas.drawLine(Offset(c.dx - maxR, c.dy), Offset(c.dx + maxR, c.dy), ring);
    canvas.drawLine(Offset(c.dx, c.dy - maxR), Offset(c.dx, c.dy + maxR), ring);

    // rotating sweep
    final sweep = Paint()
      ..shader = SweepGradient(
        colors: const [Color(0x00D5EBDC), Color(0x44D5EBDC)],
        transform: GradientRotation(t * 2 * math.pi),
      ).createShader(Rect.fromCircle(center: c, radius: maxR));
    canvas.drawCircle(c, maxR, sweep);

    // expanding pulse rings
    for (var k = 0; k < 3; k++) {
      final p = (t * 4 + k / 3) % 1.0;
      final pulse = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _mint.withValues(alpha: 0.55 * (1 - p));
      canvas.drawCircle(c, 44 + (maxR - 44) * p, pulse);
    }

    // blinking dots with faint links to the centre
    final link = Paint()
      ..strokeWidth = 1
      ..color = const Color(0x33D5EBDC);
    for (var i = 0; i < _dots.length; i++) {
      final pos = c + Offset(_dots[i].dx * maxR, _dots[i].dy * maxR);
      canvas.drawLine(c, pos, link);
      final blink = 0.55 + 0.45 * math.sin((t * 4 + i * 0.23) * 2 * math.pi);
      final color = i == 2 ? const Color(0xFFF2A58E) : _mint;
      canvas.drawCircle(pos, 9, Paint()..color = color.withValues(alpha: 0.18 * blink));
      canvas.drawCircle(pos, 4.5, Paint()..color = color.withValues(alpha: 0.5 + 0.5 * blink));
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.t != t;
}