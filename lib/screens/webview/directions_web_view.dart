import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class DirectionsButton extends StatelessWidget {
  final String
  coordinatesString; // e.g. "56.353329,25.265384 56.353071,25.265249"

  const DirectionsButton({super.key, required this.coordinatesString});

  Future<void> _openDirections(BuildContext context) async {
    try {
      // ✅ Get current location
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final double startLat = position.latitude;
      final double startLng = position.longitude;

      // ✅ Extract first coordinate from string (lng,lat format)
      final parts = coordinatesString.trim().split(' ');
      if (parts.isEmpty) throw 'No coordinates found';

      final firstPair = parts.first.split(',');
      if (firstPair.length != 2) throw 'Invalid coordinate format';

      final double destLng = double.parse(firstPair[0]);
      final double destLat = double.parse(firstPair[1]);

      debugPrint('🗺️ Start: $startLat,$startLng → Dest: $destLat,$destLng');

      // ✅ Build Google Maps directions URL
      final Uri googleMapsUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1'
        '&origin=$startLat,$startLng'
        '&destination=$destLat,$destLng'
        '&travelmode=driving',
      );

      // ✅ Open in Google Maps
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch Google Maps';
      }
    } catch (e) {
      debugPrint("🚨 Error opening directions: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to get directions: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.directions_rounded),
      label: const Text("Get Directions"),
      onPressed: () async {
        // ✅ Check and request location permission if needed
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }

        if (permission == LocationPermission.deniedForever ||
            permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission required')),
          );
          return;
        }

        // ✅ Open Google Maps with directions
        await _openDirections(context);
      },
    );
  }
}
