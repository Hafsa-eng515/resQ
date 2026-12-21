import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'theme.dart';
import 'widgets.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> with SingleTickerProviderStateMixin {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
        ..forward();

  @override
  void dispose() {
    _enter.dispose();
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
    if (!mounted) return; // on success the AuthGate swaps this screen out
    setState(() {
      _busy = false;
      _error = err;
    });
  }

  OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );

  Widget _field({
    required String label,
    required TextEditingController controller,
    required String hint,
    bool obscure = false,
    Widget? suffix,
    TextInputType? keyboard,
    TextInputAction? action,
    List<String>? autofill,
    ValueChanged<String>? onSubmitted,
  }) {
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
          textInputAction: action,
          autofillHints: autofill,
          onSubmitted: onSubmitted,
          enabled: !_busy,
          style: const TextStyle(color: C.text, fontSize: 15),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: C.muted),
            filled: true,
            fillColor: C.panel,
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            border: _border(C.border),
            enabledBorder: _border(C.border),
            focusedBorder: _border(C.primary, 1.6),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stagger(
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
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(kAppName,
                                style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: C.text)),
                            Text('RESPONDER',
                                style: TextStyle(
                                    fontSize: 9, letterSpacing: 1.4, color: C.muted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Stagger(
                    parent: _enter,
                    begin: 0.08,
                    child: RingsCard(
                      bg: C.primary,
                      ring: C.mint,
                      cx: 0.78,
                      height: 150,
                      center: Container(
                        width: 12,
                        height: 12,
                        decoration: const BoxDecoration(color: C.mint, shape: BoxShape.circle),
                      ),
                      overlay: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('FIELD RESPONSE',
                              style: TextStyle(
                                  fontSize: 10, letterSpacing: 1.3, color: Color(0xFFA9C4B5))),
                          SizedBox(height: 4),
                          Text('Ready when called.',
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Stagger(
                    parent: _enter,
                    begin: 0.16,
                    child: const Text('STAFF ACCESS',
                        style: TextStyle(fontSize: 11, letterSpacing: 1.3, color: C.muted)),
                  ),
                  const SizedBox(height: 6),
                  Stagger(
                    parent: _enter,
                    begin: 0.2,
                    child: const Text('Responder sign-in',
                        style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: C.text,
                            letterSpacing: -0.5)),
                  ),
                  const SizedBox(height: 8),
                  Stagger(
                    parent: _enter,
                    begin: 0.24,
                    child: const Text(
                      'Use your team account to receive assignments and update dispatch.',
                      style: TextStyle(fontSize: 14, color: C.muted, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Stagger(
                    parent: _enter,
                    begin: 0.3,
                    child: _field(
                      label: 'Work email',
                      controller: _email,
                      hint: 'name@example.com',
                      keyboard: TextInputType.emailAddress,
                      action: TextInputAction.next,
                      autofill: const [AutofillHints.username],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Stagger(
                    parent: _enter,
                    begin: 0.36,
                    child: _field(
                      label: 'Password',
                      controller: _password,
                      hint: 'Enter your password',
                      obscure: _hide,
                      action: TextInputAction.done,
                      autofill: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      suffix: IconButton(
                        onPressed: () => setState(() => _hide = !_hide),
                        icon: Icon(
                          _hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                          color: C.muted,
                        ),
                      ),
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
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: C.red, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(_error!,
                                      style: const TextStyle(color: C.red, fontSize: 13)),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 20),
                  Stagger(
                    parent: _enter,
                    begin: 0.44,
                    child: PrimaryButton(label: 'Sign in', busy: _busy, onPressed: _submit),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ask your dispatcher to reset your password.'),
                        ),
                      ),
                      child: const Text('Forgot password?',
                          style: TextStyle(color: C.primary, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Stagger(
                    parent: _enter,
                    begin: 0.52,
                    child: const Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.lock_outline, size: 14, color: C.muted),
                          SizedBox(width: 6),
                          Text('Authorized response staff only.',
                              style: TextStyle(color: C.muted, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}