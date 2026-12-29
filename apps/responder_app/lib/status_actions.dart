import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';
import 'theme.dart';

class StatusActions extends StatefulWidget {
  final String assignmentId;
  final String status;
  final Future<void> Function() onChanged;
  const StatusActions({
    super.key,
    required this.assignmentId,
    required this.status,
    required this.onChanged,
  });

  @override
  State<StatusActions> createState() => _StatusActionsState();
}

class _StatusActionsState extends State<StatusActions> {
  static const _steps = ['accepted', 'on_the_way', 'arrived', 'resolved'];
  static const _labels = ['Accepted', 'On the way', 'Arrived', 'Resolved'];

  bool _sending = false;
  String? _error;

  Future<void> _move(String next) async {
    if (next == 'resolved') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: C.panel,
          title: const Text('Mark as resolved?'),
          content: const Text('This closes the incident and frees your team.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Resolve')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final error = await OfferService.updateStatus(widget.assignmentId, next);
    await widget.onChanged();
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final index = _steps.indexOf(widget.status);
    if (index < 0) return const SizedBox.shrink();
    final next = index + 1 < _steps.length ? _steps[index + 1] : null;
    const buttons = {
      'on_the_way': 'We are on the way',
      'arrived': 'We have arrived',
      'resolved': 'Mark resolved',
    };

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 0; i < _steps.length; i++)
                Expanded(
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i <= index ? C.green : C.border,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(_labels[i],
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: i == index ? FontWeight.w700 : FontWeight.w400,
                              color: i <= index ? C.text : C.muted)),
                    ],
                  ),
                ),
            ],
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: C.red, fontSize: 12)),
            ),
          if (next != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _sending ? null : () => _move(next),
                style: FilledButton.styleFrom(
                    backgroundColor: C.primary, foregroundColor: Colors.white),
                child: _sending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(buttons[next]!),
              ),
            ),
          ],
        ],
      ),
    );
  }
}