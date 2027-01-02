import 'dart:async';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared/shared.dart';

class LocationSharing {
  static const _every = Duration(seconds: 7);

  static Timer? _timer;
  static bool _sending = false;

  static void Function(String? error)? onResult;

  static Future<String?> start(String uid) async {
    if (_timer != null) return null;

    if (!await Geolocator.isLocationServiceEnabled()) return 'Turn on GPS.';
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return 'Allow location permission.';
    }

    if (await FlutterForegroundTask.checkNotificationPermission() !=
        NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'duty_location',
        channelName: 'Duty location sharing',
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions:
          ForegroundTaskOptions(eventAction: ForegroundTaskEventAction.nothing()),
    );
    if (!await FlutterForegroundTask.isRunningService) {
      final result = await FlutterForegroundTask.startService(
        serviceId: 100,
        serviceTypes: [ForegroundServiceTypes.location],
        notificationTitle: 'ResQ: you are on duty',
        notificationText: 'Your location is shared with the control room.',
      );
      if (result is ServiceRequestFailure) return 'Could not start background sharing.';
    }

    _timer?.cancel();
    _timer = Timer.periodic(_every, (_) => _send(uid));
    unawaited(_send(uid));
    return null;
  }

  static Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }

  static Future<void> _send(String uid) async {
    if (_sending) return;
    _sending = true;
    try {
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(timeLimit: Duration(seconds: 10)));
      if (_timer == null) return; 
      await AppSupabase.client.from('team_members').update({
        'current_location': 'SRID=4326;POINT(${p.longitude} ${p.latitude})',
        'location_updated_at': ServerClock.now().toUtc().toIso8601String(),
      }).eq('user_id', uid);
      onResult?.call(null);
       } catch (e) {
      onResult?.call('Failed: $e');
    } finally {
      _sending = false;
    }
  }
}