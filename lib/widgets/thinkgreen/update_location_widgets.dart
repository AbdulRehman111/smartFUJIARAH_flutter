import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/thinkgreen/update_location_provider.dart';

Widget buildBinInfoCard(bool isArabic, String? binTagId) {
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// HEADER
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                color: Color(0xFF3B82F6),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              Translations.get('bin.info', isArabic ? 'ar' : 'en'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        /// CONTENT
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Row(
            children: [
              const Icon(Icons.qr_code_2_rounded, color: kBrand, size: 20),
              const SizedBox(width: 10),

              Text(
                Translations.get('bin.tagId', isArabic ? 'ar' : 'en'),
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                  fontWeight: FontWeight.w600,
                ),
              ),

              const Spacer(),

              Text(
                binTagId ?? '--',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: kBrand,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget buildLoadingState(bool isArabic) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(color: kBrand, strokeWidth: 3),
        const SizedBox(height: 20),
        Text(
          Translations.get('incident.gettingLocation', isArabic ? 'ar' : 'en'),
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF6B7280),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

Widget buildCoordinatesCard(
  bool isArabic,
  UpdateLocationState state,
  UpdateLocationNotifier notifier,
) {
  final location = notifier.activeLocation;
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF8B5CF6).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.pin_drop_rounded,
                color: Color(0xFF8B5CF6),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              Translations.get('bin.coordinates', isArabic ? 'ar' : 'en'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (location != null) ...[
          buildCoordinateRow(
            label: Translations.get('map.latitude', isArabic ? 'ar' : 'en'),
            value: location.latitude.toStringAsFixed(6),
            icon: Icons.south_rounded,
          ),
          const SizedBox(height: 12),
          buildCoordinateRow(
            label: Translations.get('map.longitude', isArabic ? 'ar' : 'en'),
            value: location.longitude.toStringAsFixed(6),
            icon: Icons.east_rounded,
          ),
        ] else
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                Translations.get('bin.noLocation', isArabic ? 'ar' : 'en'),
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ),
          ),
      ],
    ),
  );
}

Widget buildCoordinateRow({
  required String label,
  required String value,
  required IconData icon,
}) {
  return Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF9FAFB),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE5E7EB)),
    ),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFF8B5CF6), size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF6B7280),
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1F2937),
          ),
        ),
      ],
    ),
  );
}

Widget buildMapCard(
  bool isArabic,
  UpdateLocationState state,
  UpdateLocationNotifier notifier,
) {
  final location = notifier.activeLocation;

  return Container(
    height: 350,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: location ?? const LatLng(25.1288, 56.3265),
              zoom: 13,
            ),

            markers: state.markers,

            onMapCreated: (controller) {
              notifier.mapController = controller;

              if (location != null) {
                controller.animateCamera(CameraUpdate.newLatLng(location));
              }
            },

            onTap: notifier.onMapTap,

            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),

          /// INFO BANNER
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.touch_app_rounded, color: kBrand, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      Translations.get(
                        'bin.tapMapSelect',
                        isArabic ? 'ar' : 'en',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget buildCurrentLocationCard(bool isArabic, UpdateLocationState state) {
  final position = state.currentPosition;

  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF10B981), Color(0xFF059669)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF10B981).withValues(alpha: 0.3),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.my_location_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Translations.get(
                      'incident.currentLocation',
                      isArabic ? 'ar' : 'en',
                    ),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Translations.get(
                      'bin.yourPosition',
                      isArabic ? 'ar' : 'en',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        if (position != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildLocationRow(
                  icon: Icons.near_me,
                  label: Translations.get(
                    'map.latitude',
                    isArabic ? 'ar' : 'en',
                  ),
                  value: position.latitude.toStringAsFixed(6),
                ),
                const SizedBox(height: 12),
                _buildLocationRow(
                  icon: Icons.near_me,
                  label: Translations.get(
                    'map.longitude',
                    isArabic ? 'ar' : 'en',
                  ),
                  value: position.longitude.toStringAsFixed(6),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

Widget _buildLocationRow({
  required IconData icon,
  required String label,
  required String value,
  Color iconColor = Colors.white,
  Color textColor = Colors.white,
}) {
  return Row(
    children: [
      Icon(icon, color: iconColor, size: 16),
      const SizedBox(width: 8),
      Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: textColor.withValues(alpha: 0.9),
          fontWeight: FontWeight.w600,
        ),
      ),
      const Spacer(),
      Text(
        value,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w900,
          color: textColor,
        ),
      ),
    ],
  );
}
