import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'address_service.dart'; 
import 'location_service.dart';
import 'theme.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});

  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> with SingleTickerProviderStateMixin {
  String? _type;
  bool _sending = false;
  String? _error;
  _Sent? _sent;
  final _desc = TextEditingController();

  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_type == null || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final pos = await LocationService.current();
      // CHANGE 2: look up the place name (returns null if it fails, SOS still goes)
      final address = await AddressService.lookup(pos.latitude, pos.longitude);
      final text = _desc.text.trim();
      // Insert and read back the case number given by the database.
      final row = await AppSupabase.client
          .from('emergencies')
          .insert(
            Emergency.newInsert(
              type: _type!,
              lat: pos.latitude,
              lng: pos.longitude,
              description: text.isEmpty ? null : text,
              address: address, // CHANGE 3: save the address
            ),
          )
          .select('case_no')
          .single();
      if (!mounted) return;
      setState(() {
        // CHANGE 4: pass address to the confirmation screen
        _sent = _Sent(
            _type!, pos.latitude, pos.longitude, DateTime.now(), address, row['case_no'] as int);
        _sending = false;
      });
    } on LocationException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _sending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not send your request. Check your internet and try again.';
        _sending = false;
      });
    }
  }

    Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.panel,
        title: const Text('Log out?'),
        content: const Text('You will need a new verification code to sign in again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out', style: TextStyle(color: C.red)),
          ),
        ],
      ),
    );
    if (ok == true) await AppAuth.signOut();
  }

  void _reset() {
    setState(() {
      _sent = null;
      _type = null;
      _error = null;
      _desc.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _sent == null
              ? KeyedSubtree(key: const ValueKey('form'), child: _form())
              : KeyedSubtree(key: const ValueKey('done'), child: _confirmation(_sent!)),
        ),
      ),
    );
  }

  // ---------------- Form ----------------
  Widget _form() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
              Text(kAppName,
                  style: const TextStyle(
                                            fontSize: 22, fontWeight: FontWeight.w700, color: C.text)),
              const Spacer(),
              IconButton(
                tooltip: 'Log out',
                onPressed: _sending ? null : _logout,
                icon: const Icon(Icons.logout, color: C.muted),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const Text('Need help?',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: C.text)),
          const SizedBox(height: 6),
          const Text('Choose the emergency type, then press SOS. We send your location automatically.',
              style: TextStyle(fontSize: 14, color: C.muted, height: 1.4)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _typeTile('fire')),
              const SizedBox(width: 12),
              Expanded(child: _typeTile('medical')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _typeTile('accident')),
              const SizedBox(width: 12),
              Expanded(child: _typeTile('flood')),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _desc,
            maxLines: 2,
            maxLength: 200,
            style: const TextStyle(color: C.text),
            decoration: InputDecoration(
              hintText: 'Optional: what is happening?',
              hintStyle: const TextStyle(color: C.muted),
              counterStyle: const TextStyle(color: C.muted),
              filled: true,
              fillColor: C.panel,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: C.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: C.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: C.primary),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: C.red.withValues(alpha: 0.12),
                border: Border.all(color: C.red.withValues(alpha: 0.5)),
                borderRadius: BorderRadius.circular(12),
              ),
             child: Text(_error!, style: const TextStyle(color: C.red, height: 1.4)),
            ),
          Center(child: _sosButton()),
          const SizedBox(height: 14),
          Center(
            child: Text(
              _type == null ? 'Select an emergency type first' : 'Tap SOS to send help to your location',
              style: const TextStyle(color: C.muted, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeTile(String t) {
    final selected = _type == t;
    final color = typeColor(t);
    return GestureDetector(
      onTap: _sending ? null : () => setState(() => _type = t),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 92,
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : C.panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? color : C.border, width: selected ? 2 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(typeIcon(t), color: color, size: 30),
            const SizedBox(height: 8),
            Text(typeLabel(t),
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: selected ? C.text : C.body)),
          ],
        ),
      ),
    );
  }

  Widget _sosButton() {
    final enabled = _type != null && !_sending;
    final color = enabled ? C.red : const Color(0xFF8E9B93);
    return SizedBox(
      width: 230,
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (enabled && !MediaQuery.of(context).disableAnimations)
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) {
                final t = _pulse.value;
                final s = 170 + 60 * t;
                return Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: C.red.withValues(alpha: 0.35 * (1 - t)),
                  ),
                );
              },
            ),
          GestureDetector(
            onTap: enabled ? _send : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 170,
              height: 170,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: enabled
                    ? [BoxShadow(color: C.red.withValues(alpha: 0.5), blurRadius: 30)]
                    : const [],
              ),
              child: _sending
                  ? const SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(strokeWidth: 3, color: C.bg),
                    )
                  : const Text('SOS',
                      style: TextStyle(
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _confirmation(_Sent s) {
    final color = typeColor(s.type);
    final hour = s.time.hour % 12 == 0 ? 12 : s.time.hour % 12;
    final minute = s.time.minute.toString().padLeft(2, '0');
    final clock = '$hour:$minute ${s.time.hour < 12 ? 'AM' : 'PM'}';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.4, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: C.green.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: C.green, width: 2),
                ),
                child: const Icon(Icons.check, color: C.green, size: 52),
              ),
            ),
            const SizedBox(height: 22),
            const Text('Help request sent',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: C.text)),
            const SizedBox(height: 6),
            Text('Case RQ-${s.caseNo}',
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: C.text)),
            const SizedBox(height: 8),
            const Text('Your location was shared. Stay where you are and stay safe.',
                textAlign: TextAlign.center,
                style: TextStyle(color: C.muted, fontSize: 14, height: 1.4)),
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: C.panel,
                border: Border.all(color: C.border),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(typeIcon(s.type), color: color, size: 22),
                      const SizedBox(width: 10),
                      Text(typeLabel(s.type),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600, color: C.text)),
                      const Spacer(),
                      Text(clock,
                          style: const TextStyle(color: C.muted)),
                    ],
                  ),
                  const Divider(color: C.border, height: 24),
                  Row(
                    children: [
                      const Icon(Icons.place_outlined, color: C.muted, size: 18),
                      const SizedBox(width: 8),
                      // CHANGE 5: show the place name, coordinates only as fallback
                      Expanded(
                        child: Text(
                            s.address ??
                                '${s.lat.toStringAsFixed(5)}, ${s.lng.toStringAsFixed(5)}',
                            style: const TextStyle(color: C.body, fontSize: 13)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  foregroundColor: C.text,
                  side: const BorderSide(color: C.border2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sent {
  final String type;
  final double lat;
  final double lng;
  final DateTime time;
  final String? address;
  final int caseNo;
  _Sent(this.type, this.lat, this.lng, this.time, this.address, this.caseNo);
}