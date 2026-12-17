import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:url_launcher/url_launcher.dart';

class FindNearestRefrigeratorScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const FindNearestRefrigeratorScreen({super.key, this.onBack});

  @override
  ConsumerState<FindNearestRefrigeratorScreen> createState() =>
      _FindNearestRefrigeratorScreenState();
}

class _FindNearestRefrigeratorScreenState
    extends ConsumerState<FindNearestRefrigeratorScreen> {
  double _currentLatitude = 25.1262;
  double _currentLongitude = 56.3336;
  bool _isLoadingLocation = false;
  bool _isLoadingRefrigerators = false;
  String? _errorMessage;

  List<Map<String, dynamic>> _refrigerators = [];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    final t = ref.read(languageProvider.notifier);
    setState(() {
      _isLoadingLocation = true;
      _errorMessage = null;
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _errorMessage = t.t('fridge.locationDisabled');
          _isLoadingLocation = false;
        });
        _showSnack(t.t('fridge.locationDisabled'), isError: true);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _errorMessage = t.t('fridge.locationDenied');
            _isLoadingLocation = false;
          });
          _showSnack(t.t('fridge.locationDenied'), isError: true);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _errorMessage = t.t('fridge.locationPermanentDenied');
          _isLoadingLocation = false;
        });
        _showSnack(t.t('fridge.enableFromSettings'), isError: true);
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      setState(() {
        _currentLatitude = position.latitude;
        _currentLongitude = position.longitude;
        _isLoadingLocation = false;
      });
      await fetchNearestRefrigerators();
    } catch (e) {
      debugPrint('Error fetching location: $e');
      setState(() {
        _errorMessage = t.t('fridge.locationFailed');
        _isLoadingLocation = false;
      });
      _showSnack(t.t('fridge.locationFailed'), isError: true);
    }
  }

  Future<void> fetchNearestRefrigerators() async {
    final t = ref.read(languageProvider.notifier);
    setState(() {
      _isLoadingRefrigerators = true;
      _errorMessage = null;
    });

    try {
      final result = await Apis.getApiNearestFridge(
        locationX: _currentLatitude.toString(),
        locationY: _currentLongitude.toString(),
      );

      if (result != null && result['IsSucsess'] == true) {
        final List<dynamic> refrigerators = result['TypeList'] ?? [];
        setState(() {
          _refrigerators = refrigerators.map<Map<String, dynamic>>((e) {
            return {
              'id': e['id'] ?? 0,
              'nameEn': e['nameEN'] ?? 'Unknown Location',
              'nameAr': e['nameAR'] ?? 'موقع غير معروف',
              'latitude':
                  double.tryParse(e['locX']?.toString().trim() ?? '0') ?? 0.0,
              'longitude':
                  double.tryParse(e['locY']?.toString().trim() ?? '0') ?? 0.0,
              'distance': e['dist'] ?? 0.0,
            };
          }).toList();
          _isLoadingRefrigerators = false;
        });
      } else {
        setState(() {
          _errorMessage = t.t('fridge.fetchFailed');
          _isLoadingRefrigerators = false;
        });
        _showSnack(t.t('fridge.fetchFailed'), isError: true);
      }
    } catch (e) {
      debugPrint('Network error: $e');
      setState(() {
        _errorMessage = t.t('fridge.networkError');
        _isLoadingRefrigerators = false;
      });
      _showSnack(t.t('fridge.networkError'), isError: true);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFDC2626)
            : const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  double _calculateDistance(double lat, double lon) {
    const double earthRadius = 6371;
    double dLat = _degreesToRadians(lat - _currentLatitude);
    double dLon = _degreesToRadians(lon - _currentLongitude);
    double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(_currentLatitude)) *
            cos(_degreesToRadians(lat)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) => degrees * pi / 180;

  String formatDistance(double distanceKm) {
    if (distanceKm < 1) return '${(distanceKm * 1000).toStringAsFixed(0)} m';
    return '${distanceKm.toStringAsFixed(1)} km';
  }

  Future<void> _openGoogleMaps(double destLat, double destLng) async {
    final t = ref.read(languageProvider.notifier);
    final url =
        'https://www.google.com/maps/dir/?api=1&origin=$_currentLatitude,$_currentLongitude&destination=$destLat,$destLng&travelmode=driving';
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      _showSnack(t.t('fridge.cantOpenMaps'), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sortedRefrigerators = List<Map<String, dynamic>>.from(_refrigerators);
    sortedRefrigerators.sort((a, b) {
      double distA = _calculateDistance(a['latitude'], a['longitude']);
      double distB = _calculateDistance(b['latitude'], b['longitude']);
      return distA.compareTo(distB);
    });

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('fridge.title'),
              subtitle: t.t('fridge.thinkGreen'),
              category: t.t('fridge.nearestFridges'),
              icon: Icons.kitchen_rounded,
              isArabic: isAr,
              bottomWaveColor: scheme.surface,
              onBack: () {
                if (widget.onBack != null) {
                  widget.onBack!();
                } else if (Navigator.canPop(context))
                  Navigator.pop(context);
              },
            ),
            Expanded(
              child: (_isLoadingRefrigerators || _isLoadingLocation)
                  ? _buildLoadingState(t, scheme)
                  : _errorMessage != null
                  ? _buildErrorState(t, scheme, isDark)
                  : sortedRefrigerators.isEmpty
                  ? _buildEmptyState(t, scheme, isDark)
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 36),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      child: Column(
                        children: [
                          _buildStatsStrip(
                            isAr,
                            t,
                            sortedRefrigerators,
                            scheme,
                            isDark,
                          ),
                          const SizedBox(height: 10),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: sortedRefrigerators.length,
                            itemBuilder: (context, index) => _FadeInItem(
                              delay: index * 50,
                              child: _buildRefrigeratorCard(
                                sortedRefrigerators[index],
                                index,
                                isAr,
                                t,
                                scheme,
                                isDark,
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

  // ── Stats Strip ───────────────────────────────────────
  Widget _buildStatsStrip(
    bool isAr,
    LanguageNotifier t,
    List<Map<String, dynamic>> sorted,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      children: [
        Expanded(
          child: _statChip(
            icon: Icons.kitchen_rounded,
            label: t.t('fridge.total'),
            value: '${sorted.length}',
            color: kGradMiddle,
            scheme: scheme,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statChip(
            icon: Icons.near_me_rounded,
            label: t.t('fridge.nearest'),
            value: sorted.isEmpty
                ? '-'
                : formatDistance(
                    _calculateDistance(
                      sorted[0]['latitude'],
                      sorted[0]['longitude'],
                    ),
                  ),
            color: const Color(0xFF16A34A),
            scheme: scheme,
            isDark: isDark,
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: _getCurrentLocation,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .15 : .3,
                ),
              ),
            ),
            child: (_isLoadingLocation || _isLoadingRefrigerators)
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: kGradMiddle,
                    ),
                  )
                : Icon(
                    Icons.refresh_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _statChip({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? .15 : .09),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: color.withValues(alpha: .2)),
            ),
            child: Icon(icon, color: color, size: 15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Loading State ─────────────────────────────────────
  Widget _buildLoadingState(LanguageNotifier t, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 50,
            height: 50,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: kGradMiddle,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            t.t('fridge.finding'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('fridge.pleaseWait'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ── Error State ───────────────────────────────────────
  Widget _buildErrorState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [kGradStart, kGradMiddle]),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('fridge.error'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? t.t('fridge.somethingWrong'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _getCurrentLocation,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: .3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.refresh_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.t('fridge.retry'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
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

  // ── Empty State ───────────────────────────────────────
  Widget _buildEmptyState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? .3 : .5,
                ),
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 40,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('fridge.noFridges'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.t('fridge.tryRefresh'),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Refrigerator Card ─────────────────────────────────
  Widget _buildRefrigeratorCard(
    Map<String, dynamic> refrigerator,
    int index,
    bool isAr,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final double latitude = refrigerator['latitude'] ?? 0.0;
    final double longitude = refrigerator['longitude'] ?? 0.0;
    final double distance = _calculateDistance(latitude, longitude);
    final bool isNearest = index == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNearest
              ? kGold.withValues(alpha: .4)
              : scheme.outlineVariant.withValues(alpha: isDark ? 3 : 1),
          width: isNearest ? 1.5 : 1,
        ),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Left panel
            Container(
              width: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isNearest
                      ? [kGold, const Color(0xFF8B6000)]
                      : [kGradStart, kGradMiddle],
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isAr ? 0 : 15),
                  bottomLeft: Radius.circular(isAr ? 0 : 15),
                  topRight: Radius.circular(isAr ? 15 : 0),
                  bottomRight: Radius.circular(isAr ? 15 : 0),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Icon(
                    isNearest ? Icons.star_rounded : Icons.kitchen_rounded,
                    color: Colors.white.withValues(alpha: .7),
                    size: 16,
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isAr
                                ? (refrigerator['nameAr']?.toString() ??
                                      t.t('fridge.unknownLocation'))
                                : (refrigerator['nameEn']?.toString() ??
                                      t.t('fridge.unknownLocation')),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: scheme.onSurface,
                              height: 1.3,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A)
                                .withValues(alpha: isDark ? .15 : .08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF16A34A)
                                  .withValues(alpha: .25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.near_me_rounded,
                                color: Color(0xFF16A34A),
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                formatDistance(distance),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _infoTag(
                          icon: Icons.mosque_outlined,
                          text: t.t('fridge.mosque'),
                          scheme: scheme,
                          isDark: isDark,
                        ),
                        const SizedBox(width: 8),
                        _infoTag(
                          icon: Icons.tag_rounded,
                          text: '#${refrigerator['id']}',
                          scheme: scheme,
                          isDark: isDark,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _infoTag(
                            icon: Icons.location_on_rounded,
                            text:
                                '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}',
                            scheme: scheme,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    GestureDetector(
                      onTap: () => _openGoogleMaps(latitude, longitude),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [kGradStart, kGradMiddle, kGradEnd],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: kGradMiddle.withValues(alpha: .25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.directions_rounded,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              t.t('fridge.getDirections'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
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

  Widget _infoTag({
    required IconData icon,
    required String text,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: .3)
            : scheme.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Staggered Fade-In ───────────────────────────────────
class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        child: widget.child,
      ),
    );
  }
}
