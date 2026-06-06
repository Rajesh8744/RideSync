import 'package:geolocator/geolocator.dart';

class DistanceService {
  /// Calculates distance string (e.g. "1.2 km" or "500 m")
  static String getDistanceString(double distanceInMeters) {
    if (distanceInMeters >= 1000) {
      return "${(distanceInMeters / 1000).toStringAsFixed(1)} km";
    } else {
      return "${distanceInMeters.toStringAsFixed(0)} m";
    }
  }

  /// Calculates whether the other person is ahead or behind
  static String getRelativePosition(Position myPosition, double otherLat, double otherLng) {
    double distance = Geolocator.distanceBetween(
      myPosition.latitude,
      myPosition.longitude,
      otherLat,
      otherLng,
    );

    double bearing = Geolocator.bearingBetween(
      myPosition.latitude,
      myPosition.longitude,
      otherLat,
      otherLng,
    );

    String distStr = getDistanceString(distance);

    if (distance <= 15) {
      return "Nearby";
    }

    // Determine ahead/behind using my heading and bearing to the other user
    // heading is the direction the device is moving [0.0, 360.0]
    // bearing is the direction to the other point [-180.0, 180.0]
    
    // Normalize bearing to 0-360
    if (bearing < 0) {
      bearing += 360.0;
    }

    double myHeading = myPosition.heading;
    
    // If we are not moving, heading might be 0.0 or unreliable, but we do our best.
    // Calculate smallest difference
    double diff = (bearing - myHeading).abs();
    if (diff > 180) diff = 360 - diff;

    String status = diff < 90 ? "ahead" : "behind";

    return "$distStr $status";
  }
}
