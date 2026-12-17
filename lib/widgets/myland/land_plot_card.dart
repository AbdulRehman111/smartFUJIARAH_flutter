import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/land_plot_info.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/screens/myland/search_plot_map.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class LandPlotCard extends ConsumerWidget {
  final LandPlotInfo landInfo;
  final bool isCurrentLocation;
  final String kmlUrl;

  const LandPlotCard({
    super.key,
    required this.landInfo,
    required this.kmlUrl,
    this.isCurrentLocation = false,
    required bool isRTL,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String t(String key) => ref.read(languageProvider.notifier).t(key);

    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ================= MAP =================
          Card(
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            shadowColor: Colors.black26,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 180,
                width: screenWidth,
                child: Stack(
                  children: [
                    GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: LatLng(
                          landInfo.coordinates.latitude,
                          landInfo.coordinates.longitude,
                        ),
                        zoom: 16,
                      ),
                      markers: {
                        Marker(
                          markerId: const MarkerId('landPlotMarker'),
                          position: LatLng(
                            landInfo.coordinates.latitude,
                            landInfo.coordinates.longitude,
                          ),
                          infoWindow: InfoWindow(
                            title: landInfo.areaName,
                            snippet:
                                '${landInfo.plotType}, ${landInfo.plotArea}',
                          ),
                        ),
                      },
                      zoomControlsEnabled: false,
                      myLocationButtonEnabled: false,
                      mapType: MapType.normal,
                    ),

                    Positioned(top: 12, right: 12, child: _coordinateBadge()),

                    if (isCurrentLocation)
                      Positioned(top: 12, left: 12, child: _locationBadge(t)),
                  ],
                ),
              ),
            ),
          ),

          // ================= INFO =================
          Card(
            elevation: 6,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
            shadowColor: Colors.black26,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(t),
                  const SizedBox(height: 12),
                  _infoRows(t),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ================= BUTTON ROW 1 =================
          Row(
            children: [
              Expanded(
                child: _smallActionButton(
                  icon: Icons.map,
                  label: t('myAddress.openInMaps'),
                  color: Colors.green.shade700,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SearchPlotMap(kmlUrl: kmlUrl),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _smallActionButton(
                  icon: Icons.directions,
                  label: t('myAddress.showDirection'),
                  color: Colors.orange.shade700,
                  onPressed: () async {
                    final lat = landInfo.coordinates.latitude;
                    final lng = landInfo.coordinates.longitude;

                    final url =
                        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng';

                    if (await canLaunchUrl(Uri.parse(url))) {
                      await launchUrl(Uri.parse(url));
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ================= SHARE =================
          _smallActionButton(
            icon: Icons.share,
            label: t('myAddress.shareLocation'),
            color: Colors.blue.shade700,
            onPressed: () {
              Share.share(
                'Location: ${landInfo.coordinates.latitude}, ${landInfo.coordinates.longitude}',
              );
            },
            fullWidth: true,
          ),
        ],
      ),
    );
  }

  // ================= FIXED BUTTON (NO EXPANDED INSIDE) =================
  Widget _smallActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
    bool fullWidth = false,
  }) {
    final buttonContent = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: color.withValues(alpha: 0.3)),
      ),
      child: buttonContent,
    );

    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }

  Widget _coordinateBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 6),
      ],
    ),
    child: Text(
      '${landInfo.coordinates.latitude.toStringAsFixed(4)}, '
      '${landInfo.coordinates.longitude.toStringAsFixed(4)}',
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );

  Widget _locationBadge(String Function(String) t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFF16A34A),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Text(
      t('myAddress.currentLocation'),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    ),
  );

  Widget _header(String Function(String) t) {
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.location_city, color: kBrand, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t('myAddress.landInformation'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                landInfo.areaName,
                style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _infoRows(String Function(String) t) => Column(
    children: [
      _buildInfoRow(t('myAddress.areaName'), landInfo.areaName),
      _buildInfoRow(t('myAddress.plotType'), landInfo.plotType),
      _buildInfoRow(t('myAddress.plotId'), landInfo.plotId),
      _buildInfoRow(t('myAddress.plotCode'), landInfo.plotCode),
      _buildInfoRow(t('myAddress.landArea'), landInfo.plotArea),
      _buildInfoRow(t('myAddress.blockNumber'), landInfo.blockCode),
    ],
  );

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
