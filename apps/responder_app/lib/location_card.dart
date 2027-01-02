import 'package:material_ui/material_ui.dart';
import 'location_sharing.dart';
import 'theme.dart';

class LocationCard extends StatefulWidget {
  final String uid;
  final bool active;
  const LocationCard({super.key, required this.uid, required this.active});

  @override
  State<LocationCard> createState() => _LocationCardState();
}

class _LocationCardState extends State<LocationCard> {
  String? _error;
  DateTime? _sentAt;
  Future<void> _queue = Future.value(); 

  @override
  void initState() {
    super.initState();
    LocationSharing.onResult = (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        if (error == null) _sentAt = DateTime.now();
      });
    };
    _apply();
  }

  @override
  void didUpdateWidget(LocationCard old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _apply();
  }

  @override
  void dispose() {
    LocationSharing.onResult = null;
    _queue.whenComplete(LocationSharing.stop);
    super.dispose();
  }

  void _apply() {
    _queue = _queue.then((_) async {
      if (!mounted) return;
      String? error;
      try {
        if (widget.active) {
          error = await LocationSharing.start(widget.uid);
        } else {
          await LocationSharing.stop();
          _sentAt = null;
        }
      } catch (_) {
        error = 'Could not start location sharing.';
      }
      if (mounted) setState(() => _error = error);
    });
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.active && _error == null && _sentAt != null;
    final title = !widget.active
        ? 'Location sharing off'
        : live
            ? 'Sharing live location'
            : 'Starting location sharing';
    final subtitle = !widget.active
        ? 'Starts when you go on duty.'
        : _error ?? 'Updates every few seconds, also in the background.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.border),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: live ? C.primary : C.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.location_on_outlined, color: live ? Colors.white : C.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: C.text)),
                Text(subtitle,
                    style: TextStyle(
                        fontSize: 12, color: _error == null ? C.muted : C.red)),
              ],
            ),
          ),
          if (widget.active && _error != null)
            TextButton(onPressed: _apply, child: const Text('Retry')),
        ],
      ),
    );
  }
}