import 'package:web/web.dart' as web;

class AlertSound {
  static web.AudioContext? _context;

  static const _volume = 0.8; 
  static const _beeps = 3;

  static void play() {
    try {
      final context = _context ??= web.AudioContext();
      context.resume();
      for (var i = 0; i < _beeps; i++) {
        final start = context.currentTime + i * 0.3;
        final tone = context.createOscillator();
        final gain = context.createGain();
        tone.type = 'square';
        tone.frequency.value = 988;
        gain.gain.setValueAtTime(_volume, start);
        gain.gain.exponentialRampToValueAtTime(0.001, start + 0.22);
        tone.connect(gain);
        gain.connect(context.destination);
        tone.start(start);
        tone.stop(start + 0.22);
      }
    } catch (_) {
    }
  }
}