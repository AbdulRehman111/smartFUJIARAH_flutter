import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/thinkgreen/update_location_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class InspectorManjamiUpdateLocation extends ConsumerStatefulWidget {
  const InspectorManjamiUpdateLocation({super.key});

  @override
  ConsumerState<InspectorManjamiUpdateLocation> createState() =>
      _InspectorManjamiUpdateLocationState();
}

class _InspectorManjamiUpdateLocationState
    extends ConsumerState<InspectorManjamiUpdateLocation> {
  final latitudeController = TextEditingController();
  final longitudeController = TextEditingController();
  bool isGettingLocation = false;
  double? accuracy;
  @override
  void initState() {
    super.initState();

    Future.microtask(() {
      ref.read(updateLocationProvider.notifier).loadEmployeeBins();
    });
    getCurrentLocation();
  }

  Future<void> getCurrentLocation() async {
    try {
      setState(() {
        isGettingLocation = true;
      });

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        latitudeController.text = position.latitude.toStringAsFixed(6);

        longitudeController.text = position.longitude.toStringAsFixed(6);

        accuracy = position.accuracy;

        isGettingLocation = false;
      });
    } catch (e) {
      setState(() {
        isGettingLocation = false;
      });

      debugPrint("LOCATION ERROR $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);

    final languageNotifier = ref.read(languageProvider.notifier);

    final isArabic = lang.isRTL;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final locationState = ref.watch(updateLocationProvider);

    final binState = locationState.binState;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,

      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xff090E1A)
            : const Color(0xffF4F7FC),

        body: Column(
          children: [
            /// HEADER
            ExecutiveHeader(
              title: languageNotifier.t('inspector.updateBinLocation'),
              subtitle: languageNotifier.t('inspector.title'),
              category: languageNotifier.t('thinkgreen.title'),
              icon: Icons.location_on_outlined,
              isArabic: isArabic,
              bottomWaveColor: Theme.of(context).colorScheme.surface,
              onBack: () => Navigator.pop(context),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),

                child: Column(
                  children: [
                    _card(
                      isDark,

                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),

                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: .15),
                              shape: BoxShape.circle,
                            ),

                            child: const Icon(
                              Icons.gps_fixed,
                              color: Colors.green,
                            ),
                          ),

                          const SizedBox(width: 15),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                Text(
                                  languageNotifier.t(
                                    'incident.currentLocation',
                                  ),

                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                  ),
                                ),

                                const SizedBox(height: 5),

                                Text(
                                  isGettingLocation
                                      ? languageNotifier.t(
                                          'incident.gettingLocation',
                                        )
                                      : accuracy != null
                                      ? languageNotifier
                                            .t('inspector.accuracyM')
                                            .replaceAll(
                                              '{n}',
                                              accuracy!.toStringAsFixed(1),
                                            )
                                      : languageNotifier.t(
                                          'inspector.gpsReady',
                                        ),

                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          IconButton(
                            onPressed: getCurrentLocation,

                            icon: isGettingLocation
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    /// BIN DROPDOWN
                    _card(
                      isDark,
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          canvasColor: isDark
                              ? const Color(0xff182235)
                              : Colors.white,
                        ),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,

                          initialValue:
                              (binState.selectedBinId != null &&
                                  binState.selectedBinId!.isNotEmpty &&
                                  binState.bins.any(
                                    (b) => b.binId == binState.selectedBinId,
                                  ))
                              ? binState.selectedBinId
                              : null,

                          hint: Text(
                            ref
                                .read(languageProvider.notifier)
                                .t('inspector.selectBinTag'),
                            style: TextStyle(
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                          ),

                          decoration: InputDecoration(
                            labelText: ref
                                .read(languageProvider.notifier)
                                .t('inspector.binTagNo'),

                            prefixIcon: Icon(
                              Icons.delete_outline,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),

                            border: InputBorder.none,

                            labelStyle: TextStyle(
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                          ),

                          items: binState.bins.map((bin) {
                            return DropdownMenuItem<String>(
                              value: bin.binId,

                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),

                                    decoration: BoxDecoration(
                                      color: kGradMiddle.withValues(alpha: .15),

                                      borderRadius: BorderRadius.circular(8),
                                    ),

                                    child: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                    ),
                                  ),

                                  const SizedBox(width: 12),

                                  Text(
                                    bin.binTagId,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,

                                      color: isDark
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            ref
                                .read(updateLocationProvider.notifier)
                                .selectBin(value);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _input(
                      controller: latitudeController,

                      icon: Icons.my_location,

                      label: ref
                          .read(languageProvider.notifier)
                          .t('map.latitude'),

                      isDark: isDark,
                    ),

                    const SizedBox(height: 16),

                    _input(
                      controller: longitudeController,

                      icon: Icons.location_on,

                      label: ref
                          .read(languageProvider.notifier)
                          .t('map.longitude'),

                      isDark: isDark,
                    ),

                    const SizedBox(height: 30),

                    SizedBox(
                      width: double.infinity,

                      height: 52,

                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: headerPrimary,

                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),

                        onPressed: () async {
                          final user = await UserPreferences.getUser();

                          if (binState.selectedBinId == null ||
                              binState.selectedBinId!.isEmpty) {
                            DialogUtils.showErrorSnackbar(
                              languageNotifier.t('inspector.selectBinTagId'),

                              // ignore: use_build_context_synchronously
                              context,
                            );
                            return;
                          }

                          final selectedBin = binState.bins.firstWhere(
                            (bin) => bin.binId == binState.selectedBinId,
                          );

                          if (selectedBin.binTagId.isEmpty) {
                            DialogUtils.showErrorSnackbar(
                              languageNotifier.t('inspector.invalidBinTag'),
                              context,
                            );
                            return;
                          }

                          final confirmed =
                              await DialogUtils.showCustomConfirmDialog(
                                message: languageNotifier.t(
                                  'inspector.confirmUpdateLocation',
                                ),
                                context: context,
                                ref: ref,
                              );

                          if (confirmed != true) return;

                          ref
                              .read(updateLocationProvider.notifier)
                              .submit(
                                context: context,
                                binTagId: selectedBin.binTagId,
                                userID: user!.encryptedUserID,
                                isArabic: isArabic,
                              );
                        },
                        child: locationState.isSubmitting
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : Text(
                                ref
                                    .read(languageProvider.notifier)
                                    .t('inspector.updateLocation'),

                                style: const TextStyle(
                                  color: Colors.white,

                                  fontSize: 16,

                                  fontWeight: FontWeight.bold,
                                ),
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

  Widget _card(bool isDark, {required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: isDark ? const Color(0xff182235) : Colors.white,

        borderRadius: BorderRadius.circular(22),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .08),

            blurRadius: 14,

            offset: const Offset(0, 6),
          ),
        ],
      ),

      child: child,
    );
  }

  Widget _input({
    required TextEditingController controller,
    required IconData icon,
    required String label,
    required bool isDark,
    VoidCallback? onTap,
  }) {
    return _card(
      isDark,

      child: TextField(
        controller: controller,

        keyboardType: TextInputType.number,

        readOnly: onTap != null,

        decoration: InputDecoration(
          labelText: label,

          prefixIcon: Icon(icon),

          suffixIcon: onTap != null
              ? IconButton(
                  icon: const Icon(Icons.my_location),
                  onPressed: onTap,
                )
              : null,

          border: InputBorder.none,
        ),
      ),
    );
  }
}
