import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  final String message;
  LocationException(this.message);
}

class LocationService {
  /// Returns the current GPS position, or throws a LocationException with a
  /// message that is safe to show to the user.
  static Future<Position> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException('Location is turned off. Please turn on GPS and try again.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw LocationException('Location permission is needed to send help to you.');
    }
    if (permission == LocationPermission.deniedForever) {
     throw LocationException(
    'Location permission is blocked. Allow it from phone Settings > Apps > Location.');
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      throw LocationException('Could not get your location. Move to an open area and try again.');
    }
  }
}