import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

final currentLocationProvider =
    StateNotifierProvider<LocationNotifier, LocationState>((ref) {
      return LocationNotifier();
    });

class LocationState {
  final bool loading;
  final Position? position;
  final String? error;

  LocationState({this.loading = false, this.position, this.error});
}

class LocationNotifier extends StateNotifier<LocationState> {
  LocationNotifier() : super(LocationState());

  Future<void> getLocation() async {
    state = LocationState(loading: true);

    try {
      bool enabled = await Geolocator.isLocationServiceEnabled();

      if (!enabled) {
        state = LocationState(error: "Location service disabled");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      state = LocationState(position: position);
    } catch (e) {
      state = LocationState(error: e.toString());
    }
  }
}
