import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/waste_type.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:url_launcher/url_launcher.dart';

class FindNearestBinsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const FindNearestBinsScreen({super.key, this.onBack});

  @override
  ConsumerState<FindNearestBinsScreen> createState() =>
      _FindNearestBinsScreenState();
}

class _FindNearestBinsScreenState extends ConsumerState<FindNearestBinsScreen> {
  String? _selectedWasteType;
  double _currentLatitude = 25.1262;
  double _currentLongitude = 56.3336;
  bool _isLoadingLocation = false;
  bool _isLoadingWasteTypes = false;
  bool _isLoadingBins = false;
  String? _errorMessage;

  List<WasteTypeModel> _wasteTypes = [];
  List<Map<String, dynamic>> _bins = [];

  @override
  void initState() {
    super.initState();
    _loadWasteTypes();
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
          _errorMessage = t.t('bins.locationDisabled');
          _isLoadingLocation = false;
        });
        _showSnack(t.t('bins.locationDisabled'), isError: true);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _errorMessage = t.t('bins.locationDenied');
            _isLoadingLocation = false;
          });
          _showSnack(t.t('bins.locationDenied'), isError: true);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _errorMessage = t.t('bins.locationPermanentDenied');
          _isLoadingLocation = false;
        });
        _showSnack(t.t('bins.enableFromSettings'), isError: true);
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
      await fetchNearestBins();
    } catch (e) {
      debugPrint('Error fetching location: $e');
      setState(() {
        _errorMessage = t.t('bins.locationFailed');
        _isLoadingLocation = false;
      });
      _showSnack(t.t('bins.locationFailed'), isError: true);
    }
  }

  Future<void> fetchNearestBins() async {
    final t = ref.read(languageProvider.notifier);
    setState(() {
      _isLoadingBins = true;
      _errorMessage = null;
    });

    try {
      final wastetype =
          (_selectedWasteType == null || _selectedWasteType == 'all')
          ? '-1'
          : _selectedWasteType!;
      final result = await Apis.getApiNearestBins(
        locationX: _currentLatitude.toString(),
        locationY: _currentLongitude.toString(),
        wastetype: wastetype,
      );

      if (result != null && result['IsSucsess'] == true) {
        final List<dynamic> bins = result['TypeList'] ?? [];
        setState(() {
          _bins = bins.map<Map<String, dynamic>>((e) {
            return {
              'id': e['Id'] ?? 0,
              'area': e['CityName'] ?? 'Unknown Location',
              'areaAr': e['CityName'] ?? 'موقع غير معروف',
              'type': e['BinType'] ?? 'General Waste',
              'typeAr': e['BinType'] ?? 'نفايات عامة',
              'wasteTypeId': e['BinTypeID']?.toString() ?? '-1',
              'latitude':
                  double.tryParse(e['LocationX']?.toString() ?? '0') ?? 0.0,
              'longitude':
                  double.tryParse(e['LocationY']?.toString() ?? '0') ?? 0.0,
              'capacity': Random().nextInt(80) + 20,
              'icon': _getIconForBinType(e['BinType'] ?? ''),
              'color': _getColorForBinType(e['BinType'] ?? ''),
            };
          }).toList();
          _isLoadingBins = false;
        });
      } else {
        setState(() {
          _errorMessage = t.t('bins.fetchFailed');
          _isLoadingBins = false;
        });
        _showSnack(t.t('bins.fetchFailed'), isError: true);
      }
    } catch (e) {
      debugPrint('Network error: $e');
      setState(() {
        _errorMessage = t.t('bins.networkError');
        _isLoadingBins = false;
      });
      _showSnack(t.t('bins.networkError'), isError: true);
    }
  }

  Future<void> _loadWasteTypes() async {
    setState(() {
      _isLoadingWasteTypes = true;
      _errorMessage = null;
    });
    try {
      final response = await Apis.getWasteTypesApi();
      if (response != null && response['IsSucsess'] == true) {
        final List<dynamic> data = response['TypeList'] ?? [];
        setState(() {
          _wasteTypes = data.map((e) => WasteTypeModel.fromJson(e)).toList();
          _isLoadingWasteTypes = false;
        });
      } else {
        setState(() {
          _isLoadingWasteTypes = false;
          _errorMessage = 'Failed to load waste types';
        });
      }
    } catch (e) {
      setState(() {
        _isLoadingWasteTypes = false;
        _errorMessage = 'Error loading waste types';
      });
      debugPrint('Error loading waste types: $e');
    }
  }

  IconData _getIconForBinType(String binType) {
    binType = binType.toLowerCase();
    if (binType.contains('recycle')) return Icons.recycling_rounded;
    if (binType.contains('furniture')) return Icons.weekend_outlined;
    if (binType.contains('oil')) return Icons.opacity_rounded;
    if (binType.contains('food')) return Icons.restaurant_menu_rounded;
    if (binType.contains('plastic')) return Icons.delete_sweep_rounded;
    if (binType.contains('360')) return Icons.restore_from_trash_rounded;
    if (binType.contains('cbm') || binType.contains('black')) {
      return Icons.delete_forever_rounded;
    }
    if (binType.contains('50')) return Icons.eco_rounded;
    return Icons.delete_outline_rounded;
  }

  Color _getColorForBinType(String binType) {
    binType = binType.toLowerCase();
    if (binType.contains('recycle')) return const Color(0xFF16A34A);
    if (binType.contains('furniture')) return const Color(0xFF8B5CF6);
    if (binType.contains('oil')) return const Color(0xFFF59E0B);
    if (binType.contains('food')) return const Color(0xFFEF4444);
    if (binType.contains('plastic')) return const Color(0xFF3B82F6);
    if (binType.contains('360')) return const Color(0xFF06B6D4);
    if (binType.contains('cbm') || binType.contains('black')) {
      return const Color(0xFF6B7280);
    }
    if (binType.contains('50')) return const Color(0xFF16A34A);
    return kGradMiddle;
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

  List<Map<String, dynamic>> get _filteredBins {
    if (_selectedWasteType == null || _selectedWasteType == 'all') return _bins;
    return _bins
        .where((bin) => bin['wasteTypeId'] == _selectedWasteType)
        .toList();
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
      _showSnack(t.t('bins.cantOpenMaps'), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.watch(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sortedBins = List<Map<String, dynamic>>.from(_filteredBins);
    sortedBins.sort((a, b) {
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
              title: t.t('bins.title'),
              subtitle: t.t('bins.thinkGreen'),
              category: t.t('bins.nearestBins'),
              icon: Icons.location_on_rounded,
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
              child: (_isLoadingBins || _isLoadingLocation)
                  ? _buildLoadingState(t, scheme, isDark)
                  : _errorMessage != null
                  ? _buildErrorState(t, scheme, isDark)
                  : sortedBins.isEmpty && !_isLoadingWasteTypes
                  ? _buildEmptyState(t, scheme, isDark)
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 36),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      child: Column(
                        children: [
                          _buildFilterBar(isAr, t, scheme, isDark),
                          const SizedBox(height: 8),
                          _buildQuickStats(isAr, t, sortedBins, scheme, isDark),
                          const SizedBox(height: 10),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: sortedBins.length,
                            itemBuilder: (context, index) => _FadeInItem(
                              delay: index * 50,
                              child: _buildBinCard(
                                sortedBins[index],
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

  // ── Filter Bar ────────────────────────────────────────
  // Replace the _buildFilterBar method with this:

  Widget _buildFilterBar(
    bool isAr,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final selectedLabel = _selectedWasteType == null
        ? t.t('bins.filterByType')
        : _selectedWasteType == 'all'
        ? t.t('bins.allTypes')
        : _wasteTypes
                  .where((w) => w.id.toString() == _selectedWasteType)
                  .map((w) => isAr ? w.nameAr : w.nameEn)
                  .firstOrNull ??
              t.t('bins.filterByType');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGradStart, kGradMiddle]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.tune_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _isLoadingWasteTypes
                ? Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: kGradMiddle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        t.t('bins.loadingTypes'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  )
                : GestureDetector(
                    onTap: () => _showWasteTypeSheet(isAr, t, scheme, isDark),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            selectedLabel,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _selectedWasteType == null
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _getCurrentLocation,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(
                  alpha: isDark ? .3 : .5,
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(
                    alpha: isDark ? .15 : .2,
                  ),
                ),
              ),
              child: (_isLoadingLocation || _isLoadingBins)
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: kGradMiddle,
                      ),
                    )
                  : Icon(
                      Icons.refresh_rounded,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // Add this new method:

  void _showWasteTypeSheet(
    bool isAr,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.55,
        ),
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant.withValues(alpha: .4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [kGradStart, kGradMiddle],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.tune_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.t('bins.selectWasteType'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          t.t('bins.filterByType'),
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.close_rounded,
                      color: scheme.onSurfaceVariant,
                      size: 22,
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
            ),
            Flexible(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                shrinkWrap: true,
                children: [
                  _wasteTypeOption(
                    icon: Icons.select_all_rounded,
                    label: t.t('bins.allTypes'),
                    value: 'all',
                    color: kGradMiddle,
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  ..._wasteTypes.map(
                    (type) => _wasteTypeOption(
                      icon: _getIconForBinType(
                        isAr ? type.nameAr : type.nameEn,
                      ),
                      label: isAr ? type.nameAr : type.nameEn,
                      value: type.id.toString(),
                      color: _getColorForBinType(
                        isAr ? type.nameAr : type.nameEn,
                      ),
                      scheme: scheme,
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wasteTypeOption({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final isSelected =
        _selectedWasteType == value ||
        (_selectedWasteType == null && value == 'all');

    return GestureDetector(
      onTap: () {
        setState(() => _selectedWasteType = value);
        Navigator.pop(context);
        fetchNearestBins();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: isDark ? .15 : .08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: .3)
                : scheme.outlineVariant.withValues(alpha: isDark ? .08 : .15),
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
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? color : scheme.onSurface,
                ),
              ),
            ),
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Quick Stats ───────────────────────────────────────
  Widget _buildQuickStats(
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
            icon: Icons.inventory_2_rounded,
            label: t.t('bins.total'),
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
            label: t.t('bins.nearest'),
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? .15 : .09),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: color.withValues(alpha: .2)),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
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
  Widget _buildLoadingState(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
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
            t.t('bins.findingBins'),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('bins.pleaseWait'),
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
              t.t('bins.error'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? t.t('bins.somethingWrong'),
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
                      t.t('bins.retry'),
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
              t.t('bins.noBinsFound'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.t('bins.tryDifferentFilter'),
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

  // ── Bin Card ──────────────────────────────────────────
  Widget _buildBinCard(
    Map<String, dynamic> bin,
    int index,
    bool isAr,
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    final double latitude = bin['latitude'] ?? 0.0;
    final double longitude = bin['longitude'] ?? 0.0;
    final double distance = _calculateDistance(latitude, longitude);
    final bool isNearest = index == 0;
    final Color binColor = bin['color'] as Color? ?? kGradMiddle;
    final IconData binIcon =
        bin['icon'] as IconData? ?? Icons.delete_outline_rounded;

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
                    isNearest ? Icons.star_rounded : binIcon,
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bin['area']?.toString().isNotEmpty == true
                                    ? bin['area']
                                    : t.t('bins.unknownLocation'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface,
                                  height: 1.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: binColor.withValues(
                                    alpha: isDark ? .15 : .08,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: binColor.withValues(alpha: .25),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(binIcon, size: 11, color: binColor),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        bin['type']?.toString() ??
                                            t.t('bins.waste'),
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: binColor,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _infoTag(
                          icon: Icons.tag_rounded,
                          text: '#${bin['id']}',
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
                              t.t('bins.getDirections'),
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
