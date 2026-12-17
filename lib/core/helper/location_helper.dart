import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class LocationHelper {
  /// Requests location permission and ensures location services are enabled.
  /// Returns `true` if permission is granted, otherwise `false`.
  static Future<bool> requestLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint("⚠️ Location services are disabled. Please enable them.");
      return false;
    }

    // Check current permission
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      // Request permission
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint("⚠️ Location permission denied by user.");
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint("🚫 Location permissions are permanently denied.");
      return false;
    }

    debugPrint("✅ Location permission granted.");
    return true;
  }

  /// Gets the current user location, requesting permissions if necessary.
  static Future<Position?> getCurrentPosition() async {
    final hasPermission = await requestLocationPermission();
    if (!hasPermission) return null;

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }
}

String formatDistance(double distanceInKm) {
  // Convert km to meters
  double distanceInMeters = distanceInKm * 1000;

  if (distanceInMeters >= 1000) {
    // Show in km with 2 decimals
    return '${(distanceInMeters / 1000).toStringAsFixed(2)} km';
  } else {
    // Show in meters rounded
    return '${distanceInMeters.round()} m';
  }
}
