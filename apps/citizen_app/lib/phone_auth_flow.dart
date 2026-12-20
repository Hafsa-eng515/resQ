import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'theme.dart';

class PhoneAuthFlow extends StatefulWidget {
  const PhoneAuthFlow({super.key});

  @override
  State<PhoneAuthFlow> createState() => _PhoneAuthFlowState();
}

class _PhoneAuthFlowState extends State<PhoneAuthFlow> {
  String? _phone; 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.06, 0), end: Offset.zero)
                  .animate(anim),
              child: child,
            ),
          ),
          child: _phone == null
              ? _PhoneEntry(
                  key: const ValueKey('phone'),
                  onSent: (p) => setState(() => _phone = p),
                )
              : _OtpEntry(
                  key: ValueKey('otp-$_phone'),
                  phone: _phone!,
                  onChangeNumber: () => setState(() => _phone = null),
                ),
        ),
      ),
    );
  }
}

//  Phone number screen 
class _PhoneEntry extends StatefulWidget {
  final ValueChanged<String> onSent;
  const _PhoneEntry({super.key, required this.onSent});

  @override
  State<_PhoneEntry> createState() => _PhoneEntryState();
}

class _PhoneEntryState extends State<_PhoneEntry> with SingleTickerProviderStateMixin {
  final _ctrl = TextEditingController();
  bool _busy = false;
  String? _error;

  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
        ..forward();

  @override
  void dispose() {
    _enter.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    var d = _ctrl.text.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('0')) d = d.substring(1);
    if (!RegExp(r'^3\d{9}$').hasMatch(d)) {
      setState(() => _error = 'Enter a valid mobile number, for example 300 1234567.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final phone = '+92$d';
    final err = await AppAuth.sendPhoneOtp(phone);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
    if (err == null) widget.onSent(phone);
  }

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Stagger(
            parent: _enter,
            begin: 0.0,
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: C.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add, color: C.bg, size: 24),
                ),
                const SizedBox(width: 10),
                const Text(kAppName,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: C.text)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _Stagger(
            parent: _enter,
            begin: 0.08,
            child: _RingsCard(
              bg: C.primary,
              ring: const Color(0xFFD5EBDC),
              cx: 0.72,
              height: 150,
              center: Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: Color(0xFFD5EBDC),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, color: C.primary, size: 30),
              ),
              overlay: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('CITIZEN RESPONSE',
                      style: TextStyle(
                          fontSize: 10, letterSpacing: 1.3, color: Color(0xFFA9C4B5))),
                  SizedBox(height: 4),
                  Text('Help starts here.',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _Stagger(
            parent: _enter,
            begin: 0.18,
            child: const Text('Your line to\nemergency help',
                style: TextStyle(
                    fontSize: 30,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: C.text,
                    letterSpacing: -0.5)),
          ),
          const SizedBox(height: 8),
          _Stagger(
            parent: _enter,
            begin: 0.24,
            child: const Text(
              'Sign in with your phone number to report an emergency and track your response.',
              style: TextStyle(fontSize: 14, color: C.muted, height: 1.4),
            ),
          ),
          const SizedBox(height: 22),
          _Stagger(
            parent: _enter,
            begin: 0.32,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mobile number',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: C.text)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      height: 54,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: C.panel,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: C.border),
                      ),
                      child: const Text('+92',
                          style: TextStyle(fontWeight: FontWeight.w700, color: C.text)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        enabled: !_busy,
                        keyboardType: TextInputType.phone,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(11),
                        ],
                        onSubmitted: (_) => _send(),
                        style: const TextStyle(color: C.text, fontSize: 16, letterSpacing: 0.5),
                        decoration: InputDecoration(
                          hintText: '300 1234567',
                          hintStyle: const TextStyle(color: C.muted),
                          filled: true,
                          fillColor: C.panel,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          border: border(C.border),
                          enabledBorder: border(C.border),
                          focusedBorder: border(C.primary, 1.6),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text("We'll send you a 6-digit verification code.",
                    style: TextStyle(fontSize: 12, color: C.muted)),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            alignment: Alignment.topCenter,
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: C.red.withValues(alpha: 0.10),
                      border: Border.all(color: C.red.withValues(alpha: 0.45)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_error!, style: const TextStyle(color: C.red, height: 1.3)),
                  ),
          ),
          const SizedBox(height: 20),
          _Stagger(
            parent: _enter,
            begin: 0.4,
            child: _PrimaryButton(
              label: 'Send verification code',
              busy: _busy,
              onPressed: _send,
            ),
          ),
          const SizedBox(height: 22),
          _Stagger(
            parent: _enter,
            begin: 0.5,
            child: const Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, size: 14, color: C.muted),
                  SizedBox(width: 6),
                  Text('Your phone number is kept private.',
                      style: TextStyle(color: C.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//  Code (OTP) screen 
class _OtpEntry extends StatefulWidget {
  final String phone;
  final VoidCallback onChangeNumber;
  const _OtpEntry({super.key, required this.phone, required this.onChangeNumber});

  @override
  State<_OtpEntry> createState() => _OtpEntryState();
}

class _OtpEntryState extends State<_OtpEntry> with TickerProviderStateMixin {
  final _code = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;
  String? _error;
  int _left = 30;
  Timer? _timer;

  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..forward();
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _enter.dispose();
    _shake.dispose();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _left = 30;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_left <= 1) {
          _left = 0;
          t.cancel();
        } else {
          _left--;
        }
      });
    });
  }

  String get _pretty {
    final d = widget.phone.substring(3); // digits after +92
    if (d.length < 4) return widget.phone;
    return '+92 ${d.substring(0, 3)} ${d.substring(3)}';
  }

  Future<void> _verify() async {
    final code = _code.text;
    if (_busy || code.length != 6) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppAuth.verifyPhoneOtp(widget.phone, code);
    if (!mounted) return;
    if (err != null) {
      _code.clear();
      setState(() {
        _busy = false;
        _error = err;
      });
      _shake.forward(from: 0);
      _focus.requestFocus();
    }
    // On success the AuthGate swaps this screen out by itself.
  }

  Future<void> _resend() async {
    if (_left > 0 || _busy) return;
    final err = await AppAuth.sendPhoneOtp(widget.phone);
    if (!mounted) return;
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _error = null;
      _startTimer();
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('A new code was sent.')));
  }

  Widget _boxes() {
    final text = _code.text;
    final activeIndex = math.min(text.length, 5);
    return Stack(
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) => Transform.translate(
            offset: Offset(math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value), 0),
            child: child,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _focus.requestFocus(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(6, (i) {
                final filled = i < text.length;
                final active = _focus.hasFocus && i == activeIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 46,
                  height: 58,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: filled ? C.primarySoft : C.panel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _error != null
                          ? C.red
                          : (active ? C.primary : C.border),
                      width: active ? 2 : 1,
                    ),
                  ),
                  child: Text(
                    filled ? text[i] : '–',
                    style: TextStyle(
                      fontSize: filled ? 24 : 20,
                      fontWeight: FontWeight.w700,
                      color: filled ? C.text : C.border2,
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        // Invisible field that receives the keyboard input.
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: TextField(
              controller: _code,
              focusNode: _focus,
              autofocus: true,
              enableInteractiveSelection: false,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(border: InputBorder.none, counterText: ''),
              onChanged: (v) {
                setState(() => _error = null);
                if (v.length == 6) _verify();
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Stagger(
            parent: _enter,
            begin: 0.0,
            child: Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _busy ? null : widget.onChangeNumber,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: C.panel,
                      shape: BoxShape.circle,
                      border: Border.all(color: C.border),
                    ),
                    child: const Icon(Icons.arrow_back, size: 20, color: C.text),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Phone verification',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: C.text)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _Stagger(
            parent: _enter,
            begin: 0.08,
            child: _RingsCard(
              bg: C.primarySoft,
              ring: C.primary,
              cx: 0.5,
              height: 160,
              center: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: C.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.lock_outline, color: Colors.white, size: 32),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _Stagger(
            parent: _enter,
            begin: 0.18,
            child: const Text('Enter your code',
                style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: C.text,
                    letterSpacing: -0.5)),
          ),
          const SizedBox(height: 8),
          _Stagger(
            parent: _enter,
            begin: 0.24,
            child: Text('We sent a 6-digit code to $_pretty.',
                style: const TextStyle(fontSize: 14, color: C.muted, height: 1.4)),
          ),
          _Stagger(
            parent: _enter,
            begin: 0.28,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _busy ? null : widget.onChangeNumber,
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                child: const Text('Change phone number',
                    style: TextStyle(color: C.primary, fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _Stagger(parent: _enter, begin: 0.34, child: _boxes()),
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            alignment: Alignment.topCenter,
            child: _error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_error!, style: const TextStyle(color: C.red, fontSize: 13)),
                  ),
          ),
          const SizedBox(height: 22),
          _Stagger(
            parent: _enter,
            begin: 0.42,
            child: _PrimaryButton(
              label: 'Verify and continue',
              busy: _busy,
              onPressed: _code.text.length == 6 ? _verify : null,
            ),
          ),
          const SizedBox(height: 18),
          _Stagger(
            parent: _enter,
            begin: 0.5,
            child: Center(
              child: _left > 0
                  ? Text('Resend code in ${_left}s',
                      style: const TextStyle(color: C.muted, fontSize: 13))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text("Didn't get the code? ",
                            style: TextStyle(color: C.muted, fontSize: 13)),
                        GestureDetector(
                          onTap: _resend,
                          child: const Text('Resend code',
                              style: TextStyle(
                                  color: C.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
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

//  Shared small widgets 

/// Staggered fade + slide up, driven by one controller.
class _Stagger extends StatelessWidget {
  final Animation<double> parent;
  final double begin;
  final Widget child;
  const _Stagger({required this.parent, required this.begin, required this.child});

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

class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const _PrimaryButton({required this.label, required this.busy, required this.onPressed});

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

/// Rounded card with animated radar rings (pulses + blinking dots).
class _RingsCard extends StatefulWidget {
  final Color bg;
  final Color ring;
  final double cx; 
  final double height;
  final Widget center;
  final Widget? overlay;
  const _RingsCard({
    required this.bg,
    required this.ring,
    required this.cx,
    required this.height,
    required this.center,
    this.overlay,
  });

  @override
  State<_RingsCard> createState() => _RingsCardState();
}

class _RingsCardState extends State<_RingsCard> with SingleTickerProviderStateMixin {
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
  final double t; // 0..1 loop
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
      canvas.drawCircle(c, 24 + (maxR - 24) * p, pulse);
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