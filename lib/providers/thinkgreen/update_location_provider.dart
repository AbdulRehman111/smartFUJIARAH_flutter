import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/models/inspector/update_location_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/widgets/common/bottom_sheet_response.dart';

class InspectorLocationState {
  final bool loading;
  final List<EmployeeBin> bins;
  final String? selectedBinId;

  const InspectorLocationState({
    this.loading = false,

    this.bins = const [],

    this.selectedBinId,
  });

  InspectorLocationState copyWith({
    bool? loading,
    List<EmployeeBin>? bins,
    String? selectedBinId,
  }) {
    return InspectorLocationState(
      loading: loading ?? this.loading,
      bins: bins ?? this.bins,
      selectedBinId: selectedBinId,
    );
  }
}

/// STATE
class UpdateLocationState {
  final InspectorLocationState binState;

  final Position? currentPosition;
  final LatLng? selectedLocation;
  final bool isSelectFromMap;
  final bool isLoadingLocation;
  final bool isSubmitting;
  final bool hasInternet;
  final Set<Marker> markers;

  const UpdateLocationState({
    this.binState = const InspectorLocationState(),

    this.currentPosition,
    this.selectedLocation,
    this.isSelectFromMap = false,
    this.isLoadingLocation = false,
    this.isSubmitting = false,
    this.hasInternet = true,
    this.markers = const {},
  });

  UpdateLocationState copyWith({
    InspectorLocationState? binState,

    Position? currentPosition,
    LatLng? selectedLocation,
    bool? isSelectFromMap,
    bool? isLoadingLocation,
    bool? isSubmitting,
    bool? hasInternet,
    Set<Marker>? markers,
  }) {
    return UpdateLocationState(
      binState: binState ?? this.binState,

      currentPosition: currentPosition ?? this.currentPosition,

      selectedLocation: selectedLocation ?? this.selectedLocation,

      isSelectFromMap: isSelectFromMap ?? this.isSelectFromMap,

      isLoadingLocation: isLoadingLocation ?? this.isLoadingLocation,

      isSubmitting: isSubmitting ?? this.isSubmitting,

      hasInternet: hasInternet ?? this.hasInternet,

      markers: markers ?? this.markers,
    );
  }
}

/// PROVIDER
final updateLocationProvider =
    StateNotifierProvider<UpdateLocationNotifier, UpdateLocationState>(
      (ref) => UpdateLocationNotifier(),
    );

/// NOTIFIER
class UpdateLocationNotifier extends StateNotifier<UpdateLocationState> {
  UpdateLocationNotifier() : super(const UpdateLocationState()) {
    _init();
  }

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  GoogleMapController? mapController;

  Future<void> loadEmployeeBins() async {
    state = state.copyWith(binState: state.binState.copyWith(loading: true));

    try {
      final response = await Apis.getEmployeeBins();

      debugPrint("BIN RESPONSE ==> $response");

      if (response != null) {
        final list = response['TypeList'] is List
            ? response['TypeList'] as List
            : [];

        final bins = list.map<EmployeeBin>((e) {
          return EmployeeBin.fromJson(e as Map<String, dynamic>);
        }).toList();

        debugPrint("TOTAL BINS ==> ${bins.length}");

        for (var bin in bins) {
          debugPrint("BIN ==> ${bin.binId} | ${bin.binTagId}");
        }

        state = state.copyWith(
          binState: state.binState.copyWith(loading: false, bins: bins),
        );
      }
    } catch (e, stack) {
      debugPrint("Load bins error ==> $e");
      debugPrint(stack.toString());

      state = state.copyWith(binState: state.binState.copyWith(loading: false));
    }
  }

  /// INIT
  Future<void> _init() async {
    await _checkConnectivity();

    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final isConnected =
          results.isNotEmpty &&
          (results.contains(ConnectivityResult.mobile) ||
              results.contains(ConnectivityResult.wifi) ||
              results.contains(ConnectivityResult.ethernet));

      state = state.copyWith(hasInternet: isConnected);
    });

    await getCurrentLocation();
  }

  /// CONNECTIVITY
  Future<void> _checkConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();

      final isConnected =
          results.isNotEmpty &&
          (results.contains(ConnectivityResult.mobile) ||
              results.contains(ConnectivityResult.wifi) ||
              results.contains(ConnectivityResult.ethernet));

      state = state.copyWith(hasInternet: isConnected);
    } catch (_) {
      state = state.copyWith(hasInternet: false);
    }
  }

  /// LOCATION
  Future<void> getCurrentLocation() async {
    state = state.copyWith(isLoadingLocation: true);

    try {
      /// Permission handling (IMPORTANT)
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          state = state.copyWith(isLoadingLocation: false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        state = state.copyWith(isLoadingLocation: false);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final latLng = LatLng(position.latitude, position.longitude);

      state = state.copyWith(
        currentPosition: position,
        isLoadingLocation: false,
        selectedLocation: null,
        markers: {
          Marker(
            markerId: const MarkerId('current_location'),
            position: latLng,
            infoWindow: InfoWindow(
              title: 'Current Location',
              snippet:
                  '${latLng.latitude.toStringAsFixed(6)}, ${latLng.longitude.toStringAsFixed(6)}',
            ),
          ),
        },
      );

      _animateCamera(latLng);
    } catch (e) {
      state = state.copyWith(isLoadingLocation: false);
      debugPrint('Location error: $e');
    }
  }

  /// MAP TAP
  void onMapTap(LatLng position) {
    if (!state.isSelectFromMap) return;

    state = state.copyWith(
      selectedLocation: position,
      markers: {
        Marker(
          markerId: const MarkerId('selected_location'),
          position: position,
          infoWindow: InfoWindow(
            title: 'Selected Location',
            snippet:
                '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}',
          ),
        ),
      },
    );

    _animateCamera(position);
  }

  /// TOGGLE MODE
  void toggleMapMode() {
    final newMode = !state.isSelectFromMap;

    if (!newMode && state.currentPosition != null) {
      final latLng = LatLng(
        state.currentPosition!.latitude,
        state.currentPosition!.longitude,
      );

      state = state.copyWith(
        isSelectFromMap: newMode,
        selectedLocation: null,
        markers: {
          Marker(
            markerId: const MarkerId('current_location'),
            position: latLng,
          ),
        },
      );

      _animateCamera(latLng);
    } else {
      state = state.copyWith(isSelectFromMap: newMode);
    }
  }

  /// ACTIVE LOCATION
  LatLng? get activeLocation {
    if (state.isSelectFromMap && state.selectedLocation != null) {
      return state.selectedLocation;
    } else if (state.currentPosition != null) {
      return LatLng(
        state.currentPosition!.latitude,
        state.currentPosition!.longitude,
      );
    }
    return null;
  }

  /// CAMERA
  void _animateCamera(LatLng position) {
    mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: position, zoom: 15),
      ),
    );
  }

  /// SUBMIT (FULL SAME LOGIC)
  Future<void> submit({
    required BuildContext context,
    required String binTagId,
    required String userID,
    required bool isArabic,
  }) async {
    final location = activeLocation;
    if (location == null) return;

    state = state.copyWith(isSubmitting: true);

    try {
      final response = await Apis.updateCollectionLocation(
        binTagId: binTagId,
        userID: userID,
        locationX: location.latitude,
        locationY: location.longitude,
      );

      if (response != null && response['IsSucsess'] == true) {
        final status = response['status']?.toString().toLowerCase();

        if (status == 'success') {
          await showSuccessBottomSheet(
            context,
            message: Translations.get(
              'manjami.updatedSuccess',
              isArabic ? 'ar' : 'en',
            ),
            refNo: 'N/A',
            isAr: isArabic,
          );

          context.pop();
        } else {
          DialogUtils.showErrorSnackbar(
            isArabic
                ? (response['ErrorMessageAr'] ?? 'فشل التحديث')
                : (response['ErrorMessage'] ?? 'Update failed'),
            context,
          );
        }
      }
    } catch (e) {
      DialogUtils.showErrorSnackbar('Unexpected error occurred', context);

      debugPrint("❌ Submit error: $e");
    }

    state = state.copyWith(isSubmitting: false);
  }

  void selectBin(String? binId) {
    state = state.copyWith(
      binState: state.binState.copyWith(selectedBinId: binId),
    );
  }

  /// DISPOSE
  @override
  void dispose() {
    _subscription?.cancel();
    mapController?.dispose();
    super.dispose();
  }
}
