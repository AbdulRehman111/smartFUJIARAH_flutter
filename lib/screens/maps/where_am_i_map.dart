import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import 'package:geolocator/geolocator.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/services/map_tile_cache.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:latlong2/latlong.dart' as latlng;

enum MapProvider { google, mapbox, leaflet }

// ── Polygon color palette ───────────────────────────────────────────────────
class _PolyPalette {
  static const List<Color> _colors = [
    Color(0xFF2563EB),
    Color(0xFF059669),
    Color(0xFFD97706),
    Color(0xFFDC2626),
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
    Color(0xFFDB2777),
    Color(0xFF4F46E5),
    Color(0xFF16A34A),
    Color(0xFFEA580C),
    Color(0xFF9333EA),
    Color(0xFF0D9488),
  ];

  static Color get(int index, int total) {
    if (total <= 1) return kBrand;
    return _colors[index % _colors.length];
  }

  static Color fill(int index, int total) =>
      get(index, total).withValues(alpha: 0.30);

  static Color stroke(int index, int total) => get(index, total);
}

class Where_Am_I_Map extends ConsumerStatefulWidget {
  final String kmlUrl;
  const Where_Am_I_Map({super.key, required this.kmlUrl});

  @override
  ConsumerState<Where_Am_I_Map> createState() => _CurrentPolygonMapState();
}

class _CurrentPolygonMapState extends ConsumerState<Where_Am_I_Map>
    with TickerProviderStateMixin {
  // ── Controllers ───────────────────────────────────────────────────────────
  gmap.GoogleMapController? mapController;
  final MapController _flutterMapController = MapController();
  late AnimationController _pulseController;
  late AnimationController _fabController;

  // ── State ─────────────────────────────────────────────────────────────────
  gmap.LatLng? currentLocation;
  Set<gmap.Polygon> googlePolygons = {};
  List<Polygon> flutterPolygons = [];
  Set<gmap.Marker> googleMarkers = {};
  Map<gmap.PolygonId, String> polygonDescriptions = {};
  Map<gmap.PolygonId, int> polygonColorIndex = {};
  Map<gmap.PolygonId, String> polygonNames = {};
  MapProvider _provider = MapProvider.google;
  bool _isLoadingLocation = true;
  bool _hasError = false;
  int _totalPolygons = 0;
  bool _isSatellite = false;
  bool? _mapDarkOverride;
  bool _is3DMode = true; // ← Start in 3D by default

  final bool _fabExpanded = false;
  double _currentZoom = 17;
  double _currentTilt = 45; // ← Start tilted for 3D
  double _currentBearing = 30; // ← Start rotated for 3D
  String? _selectedPolygonId;
  // distance from user to selected polygon

  // ── Env ───────────────────────────────────────────────────────────────────
  final String mapboxURL = AppConfig.mapboxUrlMap;
  final String mapboxURLDark = AppConfig.mapboxUrlDarkMap;
  final String mapboxkey = AppConfig.mapboxAccessToken;
  final String mapboxSatellite = AppConfig.mapboxSatellite;
  final String appPackageName = AppConfig.appPackageName;
  final String leafletStreetMap = AppConfig.leafletStreetMap;
  final String leafletSatellite = AppConfig.leafletSatellite;

  // ── Custom map style ──────────────────────────────────────────────────────
  static const String _mapStyleLight = '''
[
  {"featureType":"poi","elementType":"labels","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","elementType":"labels","stylers":[{"visibility":"off"}]},
  {"featureType":"landscape.man_made","elementType":"geometry.fill","stylers":[{"color":"#f0f0f0"}]},
  {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#ffffff"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#e0e0e0"}]},
  {"featureType":"water","elementType":"geometry.fill","stylers":[{"color":"#d4e6f1"}]},
  {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#9ca3af"}]}
]
''';

  static const String _mapStyleDark = '''
[
  {"elementType":"geometry","stylers":[{"color":"#1d2c4d"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#8ec3b9"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#1a3646"}]},
  {"featureType":"poi","elementType":"labels","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","elementType":"labels","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#304a7d"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#255763"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#0e1626"}]},
  {"featureType":"landscape","elementType":"geometry","stylers":[{"color":"#1a2744"}]}
]
''';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    loadCurrentPolygon();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fabController.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DATA LOADING
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> loadCurrentPolygon() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      currentLocation = gmap.LatLng(pos.latitude, pos.longitude);

      googleMarkers = {
        gmap.Marker(
          markerId: const gmap.MarkerId("current_location"),
          position: currentLocation!,
          infoWindow: const gmap.InfoWindow(title: "You are here"),
        ),
      };

      final response = await http.get(Uri.parse(widget.kmlUrl));
      if (response.statusCode != 200) {
        setState(() {
          _isLoadingLocation = false;
          _hasError = true;
        });
        return;
      }

      final xmlDoc = XmlDocument.parse(response.body);
      final placemarks = xmlDoc.findAllElements('Placemark');
      final allPlacemarks = placemarks.toList();

      int validCount = 0;
      for (var p in allPlacemarks) {
        final coords = p
            .findAllElements('coordinates')
            .map((e) => e.innerText.trim())
            .join(' ');
        if (coords.isNotEmpty) validCount++;
      }

      Set<gmap.Polygon> gPolygons = {};
      List<Polygon> fPolygons = [];
      Map<gmap.PolygonId, String> descMap = {};
      Map<gmap.PolygonId, int> colorMap = {};
      Map<gmap.PolygonId, String> nameMap = {};
      int i = 0;

      for (var placemark in allPlacemarks) {
        final coords = placemark
            .findAllElements('coordinates')
            .map((e) => e.innerText.trim())
            .join(' ');
        if (coords.isEmpty) continue;

        final description =
            placemark
                .findElements('description')
                .map((e) => e.innerText.trim())
                .firstOrNull ??
            "No description available";

        final name =
            placemark
                .findElements('name')
                .map((e) => e.innerText.trim())
                .firstOrNull ??
            "Plot ${i + 1}";

        final points = coords
            .split(RegExp(r'\s+'))
            .map((c) {
              final p = c.split(',');
              if (p.length < 2) return null;
              return latlng.LatLng(double.parse(p[1]), double.parse(p[0]));
            })
            .whereType<latlng.LatLng>()
            .toList();

        if (points.isEmpty) continue;

        final gPoints = points
            .map((e) => gmap.LatLng(e.latitude, e.longitude))
            .toList();
        final polyId = gmap.PolygonId("poly_$i");

        final polyColor = _PolyPalette.stroke(i, validCount);
        final polyFill = _PolyPalette.fill(i, validCount);

        gPolygons.add(
          gmap.Polygon(
            polygonId: polyId,
            points: gPoints,
            strokeColor: polyColor,
            strokeWidth: 3,
            fillColor: polyFill,
            consumeTapEvents: true,
            onTap: () => _onPolygonTapped(polyId, gPoints.first),
          ),
        );

        fPolygons.add(
          Polygon(
            points: points,
            color: polyFill,
            borderColor: polyColor,
            borderStrokeWidth: 3,
          ),
        );

        descMap[polyId] = description;
        colorMap[polyId] = i;
        nameMap[polyId] = name;
        i++;
      }

      setState(() {
        googlePolygons = gPolygons;
        flutterPolygons = fPolygons;
        polygonDescriptions = descMap;
        polygonColorIndex = colorMap;
        polygonNames = nameMap;
        _totalPolygons = i;
        _isLoadingLocation = false;
      });
    } catch (e) {
      debugPrint("ERROR: $e");
      setState(() {
        _isLoadingLocation = false;
        _hasError = true;
      });
    }
  }

  String getTileUrl() {
    final isMapDark =
        _mapDarkOverride ?? Theme.of(context).brightness == Brightness.dark;
    switch (_provider) {
      case MapProvider.mapbox:
        if (_isSatellite && mapboxSatellite.isNotEmpty) {
          return '$mapboxSatellite$mapboxkey';
        }
        if (isMapDark && mapboxURLDark.isNotEmpty) {
          return '$mapboxURLDark$mapboxkey';
        }
        return "$mapboxURL$mapboxkey";
      case MapProvider.leaflet:
        return _isSatellite && leafletSatellite.isNotEmpty
            ? leafletSatellite
            : leafletStreetMap;
      case MapProvider.google:
        return "";
    }
  }

  void _toggleMapTheme(bool currentDarkMode) {
    HapticFeedback.selectionClick();
    final nextDarkMode = !currentDarkMode;
    setState(() => _mapDarkOverride = nextDarkMode);
    if (_provider == MapProvider.google && !_isSatellite) {
      mapController?.setMapStyle(nextDarkMode ? _mapStyleDark : _mapStyleLight);
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DISTANCE CALCULATION
  // ══════════════════════════════════════════════════════════════════════════
  double _calcDistanceMeters(gmap.LatLng from, gmap.LatLng to) {
    const earthRadius = 6371000.0;
    final dLat = _toRad(to.latitude - from.latitude);
    final dLon = _toRad(to.longitude - from.longitude);
    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(from.latitude)) *
            cos(_toRad(to.latitude)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  double _toRad(double deg) => deg * pi / 180;

  String _formatDistance(double meters, bool isAr) {
    if (meters >= 1000) {
      return isAr
          ? '${(meters / 1000).toStringAsFixed(1)} كم'
          : '${(meters / 1000).toStringAsFixed(1)} km';
    }
    return isAr
        ? '${meters.toStringAsFixed(0)} م'
        : '${meters.toStringAsFixed(0)} m';
  }

  // ══════════════════════════════════════════════════════════════════════════
  // STREET VIEW
  // ══════════════════════════════════════════════════════════════════════════
  void _openStreetView(gmap.LatLng location) {
    final url =
        'https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=${location.latitude},${location.longitude}&heading=0&pitch=0&fov=90';
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HTML PARSING
  // ══════════════════════════════════════════════════════════════════════════
  List<MapEntry<String, String>> _parseDescription(String rawHtml) {
    final List<MapEntry<String, String>> entries = [];

    final tableRowRegex = RegExp(
      r'<tr>\s*<td[^>]*>(.*?)</td>\s*<td[^>]*>(.*?)</td>\s*</tr>',
      caseSensitive: false,
      dotAll: true,
    );
    final tableMatches = tableRowRegex.allMatches(rawHtml);
    if (tableMatches.isNotEmpty) {
      for (var match in tableMatches) {
        final key = _stripHtml(match.group(1) ?? '').trim();
        final value = _stripHtml(match.group(2) ?? '').trim();
        if (key.isNotEmpty) {
          entries.add(MapEntry(key, value.isEmpty ? 'N/A' : value));
        }
      }
      return entries;
    }

    final dtDdRegex = RegExp(
      r'<dt[^>]*>(.*?)</dt>\s*<dd[^>]*>(.*?)</dd>',
      caseSensitive: false,
      dotAll: true,
    );
    final dtMatches = dtDdRegex.allMatches(rawHtml);
    if (dtMatches.isNotEmpty) {
      for (var match in dtMatches) {
        final key = _stripHtml(match.group(1) ?? '').trim();
        final value = _stripHtml(match.group(2) ?? '').trim();
        if (key.isNotEmpty) {
          entries.add(MapEntry(key, value.isEmpty ? 'N/A' : value));
        }
      }
      return entries;
    }

    final cleanText = _stripHtml(rawHtml);
    final lines = cleanText.split(RegExp(r'[\n\r]+'));
    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;
      if (RegExp(
        r'^(Directions|Share|Location|Get)$',
        caseSensitive: false,
      ).hasMatch(line)) {
        continue;
      }
      if (line.startsWith('http')) continue;

      final colonIdx = line.indexOf(':');
      if (colonIdx > 0 && colonIdx < line.length - 1) {
        final key = line.substring(0, colonIdx).trim();
        final value = line.substring(colonIdx + 1).trim();
        if (key.isNotEmpty && key.length < 50) {
          entries.add(MapEntry(key, value.isEmpty ? 'N/A' : value));
          continue;
        }
      }
      if (line.isNotEmpty) {
        entries.add(MapEntry('', line));
      }
    }
    return entries;
  }

  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  IconData _fieldIcon(String key) {
    final k = key.toLowerCase();
    if (k.contains('name') || k.contains('اسم') || k.contains('owner')) {
      return Icons.person_rounded;
    }
    if (k.contains('area') || k.contains('مساحة') || k.contains('size')) {
      return Icons.straighten_rounded;
    }
    if (k.contains('type') ||
        k.contains('نوع') ||
        k.contains('category') ||
        k.contains('land use')) {
      return Icons.category_rounded;
    }
    if (k.contains('zone') ||
        k.contains('منطقة') ||
        k.contains('district') ||
        k.contains('sector')) {
      return Icons.grid_view_rounded;
    }
    if (k.contains('plot') || k.contains('parcel') || k.contains('رقم')) {
      return Icons.pin_rounded;
    }
    if (k.contains('status') || k.contains('حالة')) return Icons.info_rounded;
    if (k.contains('permit') || k.contains('license') || k.contains('رخصة')) {
      return Icons.badge_rounded;
    }
    if (k.contains('date') || k.contains('تاريخ') || k.contains('year')) {
      return Icons.calendar_today_rounded;
    }
    if (k.contains('address') ||
        k.contains('عنوان') ||
        k.contains('location') ||
        k.contains('street')) {
      return Icons.location_on_rounded;
    }
    if (k.contains('phone') || k.contains('mobile') || k.contains('هاتف')) {
      return Icons.phone_rounded;
    }
    if (k.contains('email') || k.contains('بريد')) return Icons.email_rounded;
    if (k.contains('height') ||
        k.contains('floor') ||
        k.contains('ارتفاع') ||
        k.contains('طابق')) {
      return Icons.height_rounded;
    }
    if (k.contains('number') ||
        k.contains('no') ||
        k.contains('id') ||
        k.contains('#')) {
      return Icons.tag_rounded;
    }
    if (k.contains('description') || k.contains('وصف') || k.contains('note')) {
      return Icons.notes_rounded;
    }
    return Icons.label_outline_rounded;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // AREA CALCULATION
  // ══════════════════════════════════════════════════════════════════════════
  double _calcArea(List<gmap.LatLng> points) {
    if (points.length < 3) return 0;
    double area = 0;
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      area += points[i].longitude * points[j].latitude;
      area -= points[j].longitude * points[i].latitude;
    }
    return (area.abs() / 2) * 111319.9 * 111319.9;
  }

  String _formatArea(double sqMeters, bool isAr) {
    if (sqMeters > 10000) {
      final ha = sqMeters / 10000;
      return isAr
          ? '${ha.toStringAsFixed(2)} هكتار'
          : '${ha.toStringAsFixed(2)} ha';
    }
    return isAr
        ? '${sqMeters.toStringAsFixed(0)} م²'
        : '${sqMeters.toStringAsFixed(0)} m²';
  }

  gmap.LatLng _polygonCenter(List<gmap.LatLng> points) {
    double lat = 0, lng = 0;
    for (final p in points) {
      lat += p.latitude;
      lng += p.longitude;
    }
    return gmap.LatLng(lat / points.length, lng / points.length);
  }

  double _polygonPerimeter(List<gmap.LatLng> points) {
    double total = 0;
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      total += _calcDistanceMeters(points[i], points[j]);
    }
    return total;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // POLYGON TAP → LAND INFORMATION SHEET
  // ══════════════════════════════════════════════════════════════════════════
  void _onPolygonTapped(gmap.PolygonId polygonId, gmap.LatLng tapLocation) {
    final rawDescription =
        polygonDescriptions[polygonId] ?? "No description found";
    final languageNotifier = ref.read(languageProvider.notifier);
    final languageState = ref.read(languageProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = languageState.isRTL;

    final colorIdx = polygonColorIndex[polygonId] ?? 0;
    final polyColor = _PolyPalette.get(colorIdx, _totalPolygons);
    final plotName = polygonNames[polygonId] ?? 'Plot ${colorIdx + 1}';
    final parsedFields = _parseDescription(rawDescription);

    String fallbackText = parseHtmlString(rawDescription)
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'\bDirections\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\bShare\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\bLocation\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\bGet\b', caseSensitive: false), '')
        .trim();
    if (fallbackText.isEmpty) {
      fallbackText = isAr
          ? "لا توجد معلومات إضافية لهذه القطعة."
          : "No additional information available for this plot.";
    }

    final polyPoints = googlePolygons
        .firstWhere((p) => p.polygonId == polygonId)
        .points;
    final area = _calcArea(polyPoints);
    final vertexCount = polyPoints.length;
    final perimeter = _polygonPerimeter(polyPoints);
    final center = _polygonCenter(polyPoints);

    // Calculate distance from user
    double? distFromUser;
    if (currentLocation != null) {
      distFromUser = _calcDistanceMeters(currentLocation!, center);
    }

    setState(() => _selectedPolygonId = polygonId.value);

    HapticFeedback.mediumImpact();

    // Animate camera to polygon
    if (_provider == MapProvider.google && mapController != null) {
      mapController!.animateCamera(
        gmap.CameraUpdate.newCameraPosition(
          gmap.CameraPosition(
            target: center,
            zoom: 18.5,
            tilt: _is3DMode ? 55 : 0,
            bearing: _is3DMode ? 30 : 0,
          ),
        ),
      );
    } else if (_provider != MapProvider.google && polyPoints.isNotEmpty) {
      final mapCoordinates = polyPoints
          .map((point) => latlng.LatLng(point.latitude, point.longitude))
          .toList(growable: false);
      final viewportHeight = MediaQuery.sizeOf(context).height;

      _flutterMapController.fitCamera(
        CameraFit.coordinates(
          coordinates: mapCoordinates,
          padding: EdgeInsets.fromLTRB(40, 52, 40, viewportHeight * .55),
          minZoom: 13,
          maxZoom: 19.5,
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Stack(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(ctx).pop(),
            child: Container(color: Colors.transparent),
          ),
          DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.30,
            maxChildSize: 0.92,
            builder: (_, scrollController) => Container(
              decoration: BoxDecoration(
                color: isDark ? scheme.surfaceContainerHigh : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.50 : 0.16),
                    blurRadius: 32,
                    offset: const Offset(0, -10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // ── Header ────────────────────────────────────────────
                  _buildSheetHeader(
                    languageNotifier: languageNotifier,
                    plotName: plotName,
                    polyColor: polyColor,
                    isAr: isAr,
                    isDark: isDark,
                    scheme: scheme,
                    distFromUser: distFromUser,
                  ),

                  // ── Body ──────────────────────────────────────────────
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Hero stats
                          _buildHeroStats(
                            area: area,
                            vertexCount: vertexCount,
                            perimeter: perimeter,
                            tapLocation: tapLocation,
                            polyColor: polyColor,
                            isAr: isAr,
                            isDark: isDark,
                            scheme: scheme,
                          ),

                          const SizedBox(height: 22),

                          // Land details
                          _sectionHeader(
                            icon: Icons.article_rounded,
                            label: ref
                                .read(languageProvider.notifier)
                                .t('map.landDetails'),
                            count: parsedFields.length,
                            isDark: isDark,
                            scheme: scheme,
                          ),
                          const SizedBox(height: 10),

                          if (parsedFields.isNotEmpty)
                            _buildParsedDetails(
                              parsedFields,
                              polyColor,
                              isDark,
                              scheme,
                            )
                          else
                            _buildFallbackCard(fallbackText, isDark, scheme),

                          const SizedBox(height: 18),

                          // Coordinates
                          _sectionHeader(
                            icon: Icons.my_location_rounded,
                            label: ref
                                .read(languageProvider.notifier)
                                .t('map.location'),
                            isDark: isDark,
                            scheme: scheme,
                          ),
                          const SizedBox(height: 10),
                          _buildCoordinatesCard(
                            tapLocation: tapLocation,
                            polyColor: polyColor,
                            isAr: isAr,
                            isDark: isDark,
                            scheme: scheme,
                          ),

                          const SizedBox(height: 24),

                          // Actions
                          _buildActionButtons(
                            languageNotifier: languageNotifier,
                            tapLocation: tapLocation,
                            polyColor: polyColor,
                            isAr: isAr,
                            isDark: isDark,
                            scheme: scheme,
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
    ).whenComplete(() {
      setState(() => _selectedPolygonId = null);
    });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SHEET COMPONENTS
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildSheetHeader({
    required dynamic languageNotifier,
    required String plotName,
    required Color polyColor,
    required bool isAr,
    required bool isDark,
    required ColorScheme scheme,
    double? distFromUser,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                  border: _totalPolygons > 1
                      ? Border.all(
                          color: polyColor.withValues(alpha: 0.8),
                          width: 2.5,
                        )
                      : Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: const Icon(
                  Icons.landscape_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      languageNotifier.t("myAddress.landInformation"),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (_totalPolygons > 1) ...[
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: polyColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: polyColor.withValues(alpha: 0.4),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            plotName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.75),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (distFromUser != null) ...[
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            width: 3,
                            height: 3,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.4),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Icon(
                            Icons.near_me_rounded,
                            size: 10,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            _formatDistance(distFromUser, isAr),
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.white.withValues(alpha: 0.65),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.20),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ref.read(languageProvider.notifier).t('map.official'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStats({
    required double area,
    required int vertexCount,
    required double perimeter,
    required gmap.LatLng tapLocation,
    required Color polyColor,
    required bool isAr,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHighest.withValues(alpha: 0.5)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.2)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _heroStatTile(
                  icon: Icons.square_foot_rounded,
                  label: ref.read(languageProvider.notifier).t('map.area'),
                  value: _formatArea(area, isAr),
                  color: polyColor,
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
              Container(
                width: 1,
                height: 48,
                color: isDark
                    ? scheme.outlineVariant.withValues(alpha: 0.2)
                    : const Color(0xFFE2E8F0),
              ),
              Expanded(
                child: _heroStatTile(
                  icon: Icons.straighten_rounded,
                  label: ref.read(languageProvider.notifier).t('map.perimeter'),
                  value: _formatDistance(perimeter, isAr),
                  color: const Color(0xFF059669),
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
              Container(
                width: 1,
                height: 48,
                color: isDark
                    ? scheme.outlineVariant.withValues(alpha: 0.2)
                    : const Color(0xFFE2E8F0),
              ),
              Expanded(
                child: _heroStatTile(
                  icon: Icons.hexagon_outlined,
                  label: ref.read(languageProvider.notifier).t('map.vertices'),
                  value: '$vertexCount',
                  color: const Color(0xFF7C3AED),
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
            ],
          ),
          Divider(
            height: 1,
            color: isDark
                ? scheme.outlineVariant.withValues(alpha: 0.15)
                : const Color(0xFFE2E8F0),
          ),
          Row(
            children: [
              Expanded(
                child: _heroStatTile(
                  icon: Icons.north_rounded,
                  label: ref.read(languageProvider.notifier).t('map.latitude'),
                  value: tapLocation.latitude.toStringAsFixed(5),
                  color: const Color(0xFF0891B2),
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
              Container(
                width: 1,
                height: 48,
                color: isDark
                    ? scheme.outlineVariant.withValues(alpha: 0.2)
                    : const Color(0xFFE2E8F0),
              ),
              Expanded(
                child: _heroStatTile(
                  icon: Icons.east_rounded,
                  label: ref.read(languageProvider.notifier).t('map.longitude'),
                  value: tapLocation.longitude.toStringAsFixed(5),
                  color: const Color(0xFFD97706),
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroStatTile({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.15 : 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(height: 7),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: isDark ? scheme.onSurface : kText1,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
              color: isDark ? scheme.onSurfaceVariant : kText2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required String label,
    int? count,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Row(
      children: [
        Icon(icon, size: 15, color: isDark ? scheme.onSurfaceVariant : kText2),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isDark ? scheme.onSurfaceVariant : kText2,
            letterSpacing: 0.2,
          ),
        ),
        if (count != null && count > 0) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.onSurfaceVariant.withValues(alpha: 0.12)
                  : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: isDark ? scheme.onSurfaceVariant : kText2,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildParsedDetails(
    List<MapEntry<String, String>> fields,
    Color polyColor,
    bool isDark,
    ColorScheme scheme,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHighest : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.25)
              : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            for (int i = 0; i < fields.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 46,
                  color: isDark
                      ? scheme.outlineVariant.withValues(alpha: 0.12)
                      : const Color(0xFFF1F5F9),
                ),
              _buildFieldRow(fields[i], polyColor, isDark, scheme, index: i),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFieldRow(
    MapEntry<String, String> field,
    Color polyColor,
    bool isDark,
    ColorScheme scheme, {
    required int index,
  }) {
    final hasKey = field.key.isNotEmpty;

    if (!hasKey) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Text(
          field.value,
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: isDark ? scheme.onSurface : kText1,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 1),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: polyColor.withValues(alpha: isDark ? 0.12 : 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _fieldIcon(field.key),
              size: 14,
              color: polyColor.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.key.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? scheme.onSurfaceVariant.withValues(alpha: 0.7)
                        : kText2.withValues(alpha: 0.7),
                    letterSpacing: 0.8,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  field.value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isDark ? scheme.onSurface : kText1,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackCard(String text, bool isDark, ColorScheme scheme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHighest : kSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.3)
              : kBorder,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: isDark ? scheme.onSurfaceVariant : kText2,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                height: 1.65,
                color: isDark ? scheme.onSurface : kText1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoordinatesCard({
    required gmap.LatLng tapLocation,
    required Color polyColor,
    required bool isAr,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: polyColor.withValues(alpha: isDark ? 0.10 : 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: polyColor.withValues(alpha: isDark ? 0.22 : 0.12),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _coordTile(
                  label: ref.read(languageProvider.notifier).t('map.latitude'),
                  value: tapLocation.latitude.toStringAsFixed(6),
                  icon: Icons.north_rounded,
                  polyColor: polyColor,
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: polyColor.withValues(alpha: 0.15),
              ),
              Expanded(
                child: _coordTile(
                  label: ref.read(languageProvider.notifier).t('map.longitude'),
                  value: tapLocation.longitude.toStringAsFixed(6),
                  icon: Icons.east_rounded,
                  polyColor: polyColor,
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              Clipboard.setData(
                ClipboardData(
                  text: '${tapLocation.latitude}, ${tapLocation.longitude}',
                ),
              );
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ref.read(languageProvider.notifier).t('map.copied'),
                  ),
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(milliseconds: 1200),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: polyColor.withValues(alpha: isDark ? 0.12 : 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: polyColor.withValues(alpha: isDark ? 0.20 : 0.12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.copy_rounded, size: 13, color: polyColor),
                  const SizedBox(width: 6),
                  Text(
                    ref
                        .read(languageProvider.notifier)
                        .t('map.copyCoordinates'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: polyColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _coordTile({
    required String label,
    required String value,
    required IconData icon,
    required Color polyColor,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: polyColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 12, color: polyColor),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? scheme.onSurfaceVariant : kText2,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? scheme.onSurface : kText1,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons({
    required dynamic languageNotifier,
    required gmap.LatLng tapLocation,
    required Color polyColor,
    required bool isAr,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _actionBtn(
                icon: Icons.directions_rounded,
                label: languageNotifier.t("myAddress.showDirection"),
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle],
                ),
                onTap: () {
                  HapticFeedback.lightImpact();
                  final url = getDirectionsUrl(
                    latitude: tapLocation.latitude,
                    longitude: tapLocation.longitude,
                  );
                  launchUrl(
                    Uri.parse(url),
                    mode: LaunchMode.externalApplication,
                  );
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _actionBtn(
                icon: Icons.share_rounded,
                label: languageNotifier.t("myAddress.shareLocation"),
                gradient: _totalPolygons > 1
                    ? LinearGradient(
                        colors: [polyColor, polyColor.withValues(alpha: 0.85)],
                      )
                    : const LinearGradient(
                        colors: [Color(0xFF0891B2), Color(0xFF0E7490)],
                      ),
                onTap: () {
                  HapticFeedback.lightImpact();
                  final text = getShareText(
                    isAr,
                    tapLocation.latitude,
                    tapLocation.longitude,
                  );
                  Share.share(text);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // ── Street View Button ──
        GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            _openStreetView(tapLocation);
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHighest
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? scheme.outlineVariant.withValues(alpha: 0.3)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.streetview_rounded,
                    size: 16,
                    color: Color(0xFFF59E0B),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  ref.read(languageProvider.notifier).t('map.streetView'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? scheme.onSurface : kText1,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.open_in_new_rounded,
                  size: 13,
                  color: isDark ? scheme.onSurfaceVariant : kText2,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        // ── Open in Google Maps ──
        GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            final url =
                'https://www.google.com/maps/search/?api=1&query=${tapLocation.latitude},${tapLocation.longitude}';
            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
          },
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHighest
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? scheme.outlineVariant.withValues(alpha: 0.3)
                    : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF16A34A).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.map_rounded,
                    size: 16,
                    color: Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  ref.read(languageProvider.notifier).t('map.openGoogleMaps'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? scheme.onSurface : kText1,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.open_in_new_rounded,
                  size: 13,
                  color: isDark ? scheme.onSurfaceVariant : kText2,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionBtn({
    required IconData icon,
    required String label,
    required LinearGradient gradient,
    required VoidCallback onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: gradient.colors.first.withValues(alpha: 0.30),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  // ══════════════════════════════════════════════════════════════════════════
  // MAP BUILDERS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildMap() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isMapDark = _mapDarkOverride ?? isDark;
    final scheme = Theme.of(context).colorScheme;
    final isAr = ref.watch(languageProvider).isRTL;

    Widget mapWidget;

    if (_provider == MapProvider.google && _isLoadingLocation) {
      // Let location and KML loading finish before creating the native map.
      // GoogleMap can otherwise initialize at its fallback camera and fail to
      // recenter reliably when the map is first opened.
      mapWidget = ColoredBox(color: scheme.surface);
    } else if (_provider == MapProvider.google) {
      mapWidget = gmap.GoogleMap(
        myLocationEnabled: currentLocation != null,
        myLocationButtonEnabled: false,
        markers: googleMarkers,
        polygons: googlePolygons,
        mapType: _isSatellite ? gmap.MapType.hybrid : gmap.MapType.normal,
        buildingsEnabled: true,
        tiltGesturesEnabled: true,
        rotateGesturesEnabled: true,
        compassEnabled: false,
        zoomControlsEnabled: false,
        initialCameraPosition: gmap.CameraPosition(
          target: currentLocation ?? const gmap.LatLng(25.2660, 56.3520),
          zoom: 17,
          tilt: 45, // ← 3D on load
          bearing: 30, // ← Slight rotation for depth
        ),
        onMapCreated: (c) {
          mapController = c;
          c.setMapStyle(
            _isSatellite ? null : (isMapDark ? _mapStyleDark : _mapStyleLight),
          );
        },
        onCameraMove: (pos) {
          _currentZoom = pos.zoom;
          _currentTilt = pos.tilt;
          _currentBearing = pos.bearing;
        },
      );
    } else {
      mapWidget = FlutterMap(
        mapController: _flutterMapController,
        options: MapOptions(
          initialCenter: latlng.LatLng(
            currentLocation?.latitude ?? 25.2660,
            currentLocation?.longitude ?? 56.3520,
          ),
          initialZoom: 15,
          onTap: (_, point) => _handleFlutterPolygonTap(point),
        ),
        children: [
          TileLayer(
            urlTemplate: getTileUrl(),
            tileBuilder:
                isMapDark &&
                    !_isSatellite &&
                    (_provider == MapProvider.leaflet ||
                        (_provider == MapProvider.mapbox &&
                            mapboxURLDark.isEmpty))
                ? darkModeTileBuilder
                : null,
            userAgentPackageName: appPackageName,
            tileProvider: MapTileCache.isReady
                ? FMTCTileProvider(
                    stores: const {
                      'mapStore': BrowseStoreStrategy.readUpdateCreate,
                    },
                  )
                : NetworkTileProvider(),
          ),
          MarkerLayer(
            markers: [
              if (currentLocation != null)
                Marker(
                  point: latlng.LatLng(
                    currentLocation!.latitude,
                    currentLocation!.longitude,
                  ),
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.blue,
                    size: 40,
                  ),
                ),
            ],
          ),
          PolygonLayer(polygons: flutterPolygons),
        ],
      );
    }

    return Stack(
      children: [
        mapWidget,

        if (currentLocation != null)
          Positioned(
            top: 12,
            left: isAr ? null : 12,
            right: isAr ? 12 : null,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 210),
              padding: const EdgeInsetsDirectional.fromSTEB(10, 9, 14, 9),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF101B2B).withValues(alpha: .94)
                    : Colors.white.withValues(alpha: .96),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: .10)
                      : Colors.white,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? .27 : .13),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0E9F83), Color(0xFF36C99A)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.my_location_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ref.read(languageProvider.notifier).t('map.me'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark ? scheme.onSurface : kText1,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${currentLocation!.latitude.toStringAsFixed(4)}, '
                          '${currentLocation!.longitude.toStringAsFixed(4)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark ? scheme.onSurfaceVariant : kText2,
                            fontSize: 9,
                            fontWeight: FontWeight.w500,
                            letterSpacing: .15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 7),
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF26B989),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),

        // ── Top-right map controls ──────────────────────────────────
        Positioned(
          top: 12,
          right: isAr ? null : 12,
          left: isAr ? 12 : null,
          child: Column(
            children: [
              _mapControlBtn(
                icon: _isSatellite
                    ? Icons.satellite_alt_rounded
                    : Icons.map_rounded,
                label: _isSatellite
                    ? ref.read(languageProvider.notifier).t('map.satellite')
                    : ref.read(languageProvider.notifier).t('map.map'),
                isActive: _isSatellite,
                isDark: isDark,
                scheme: scheme,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isSatellite = !_isSatellite);
                  if (_provider == MapProvider.google &&
                      mapController != null) {
                    mapController!.animateCamera(
                      gmap.CameraUpdate.newCameraPosition(
                        gmap.CameraPosition(
                          target:
                              currentLocation ??
                              const gmap.LatLng(25.2660, 56.3520),
                          zoom: _isSatellite ? 18 : 17,
                          tilt: _isSatellite ? 55 : (_is3DMode ? 45 : 0),
                          bearing: _isSatellite ? 30 : (_is3DMode ? 30 : 0),
                        ),
                      ),
                    );
                    mapController!.setMapStyle(
                      _isSatellite
                          ? null
                          : (isMapDark ? _mapStyleDark : _mapStyleLight),
                    );
                  }
                },
              ),
              const SizedBox(height: 8),
              _mapControlBtn(
                icon: isMapDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                label: isMapDark
                    ? ref.read(languageProvider.notifier).t('map.dark')
                    : ref.read(languageProvider.notifier).t('map.light'),
                isActive: isMapDark,
                isDark: isDark,
                scheme: scheme,
                onTap: () => _toggleMapTheme(isMapDark),
              ),
              const SizedBox(height: 8),
              if (_provider == MapProvider.google)
                _mapControlBtn(
                  icon: Icons.threed_rotation_rounded,
                  label: isAr ? '3D' : '3D',
                  isActive: _is3DMode,
                  isDark: isDark,
                  scheme: scheme,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    setState(() => _is3DMode = !_is3DMode);
                    mapController?.animateCamera(
                      gmap.CameraUpdate.newCameraPosition(
                        gmap.CameraPosition(
                          target:
                              currentLocation ??
                              const gmap.LatLng(25.2660, 56.3520),
                          zoom: _is3DMode ? 18 : 17,
                          tilt: _is3DMode ? 55 : 0,
                          bearing: _is3DMode ? 30 : 0,
                        ),
                      ),
                    );
                  },
                ),
              if (_provider == MapProvider.google) const SizedBox(height: 8),
              // Street View shortcut
              _mapControlBtn(
                icon: Icons.streetview_rounded,
                label: ref.read(languageProvider.notifier).t('map.street'),
                isActive: false,
                isDark: isDark,
                scheme: scheme,
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (currentLocation != null) {
                    _openStreetView(currentLocation!);
                  }
                },
              ),
              const SizedBox(height: 8),
              // My Location
              _mapControlBtn(
                icon: Icons.my_location_rounded,
                label: ref.read(languageProvider.notifier).t('map.me'),
                isActive: false,
                isDark: isDark,
                scheme: scheme,
                onTap: () {
                  HapticFeedback.lightImpact();
                  if (currentLocation != null) {
                    if (_provider == MapProvider.google) {
                      mapController?.animateCamera(
                        gmap.CameraUpdate.newCameraPosition(
                          gmap.CameraPosition(
                            target: currentLocation!,
                            zoom: 17,
                            tilt: _is3DMode ? 45 : 0,
                            bearing: _is3DMode ? 30 : 0,
                          ),
                        ),
                      );
                    } else {
                      _flutterMapController.move(
                        latlng.LatLng(
                          currentLocation!.latitude,
                          currentLocation!.longitude,
                        ),
                        15,
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),

        // ── Bottom info bar ─────────────────────────────────────────
        if (_totalPolygons > 0)
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? scheme.surfaceContainerHigh.withValues(alpha: 0.95)
                    : Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark
                      ? scheme.outlineVariant.withValues(alpha: 0.2)
                      : const Color(0xFFE2E8F0),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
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
                      Icons.touch_app_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isAr
                              ? 'اضغط على أي قطعة أرض لعرض التفاصيل'
                              : 'Tap any plot to view details',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDark ? scheme.onSurface : kText1,
                          ),
                        ),
                        Text(
                          isAr
                              ? '$_totalPolygons قطعة متاحة'
                              : '$_totalPolygons plots available',
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark ? scheme.onSurfaceVariant : kText2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Polygon legend dots
                  if (_totalPolygons > 1 && _totalPolygons <= 6)
                    Row(
                      children: List.generate(
                        _totalPolygons,
                        (i) => Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 3),
                          decoration: BoxDecoration(
                            color: _PolyPalette.get(i, _totalPolygons),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : Colors.black.withValues(alpha: 0.1),
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _mapControlBtn({
    required IconData icon,
    required String label,
    required bool isActive,
    required bool isDark,
    required ColorScheme scheme,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: isActive
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kGradStart, kGradMiddle],
                    )
                  : null,
              color: isActive
                  ? null
                  : (isDark
                        ? const Color(0xFF101B2B).withValues(alpha: .94)
                        : Colors.white.withValues(alpha: .96)),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: isActive
                    ? Colors.white.withValues(alpha: .25)
                    : (isDark
                          ? scheme.outlineVariant.withValues(alpha: .24)
                          : Colors.white),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? .25 : .12),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 19,
              color: isActive
                  ? Colors.white
                  : (isDark ? scheme.onSurface : kText1),
            ),
          ),
        ),
      ),
    );
  }

  void _handleFlutterPolygonTap(latlng.LatLng tapPoint) {
    for (int i = 0; i < flutterPolygons.length; i++) {
      if (_isPointInPolygon(tapPoint, flutterPolygons[i].points)) {
        _onPolygonTapped(
          gmap.PolygonId("poly_$i"),
          gmap.LatLng(tapPoint.latitude, tapPoint.longitude),
        );
        return;
      }
    }
  }

  bool _isPointInPolygon(latlng.LatLng point, List<latlng.LatLng> polygon) {
    int intersectCount = 0;
    for (int j = 0; j < polygon.length - 1; j++) {
      final a = polygon[j];
      final b = polygon[j + 1];
      if (((a.latitude > point.latitude) != (b.latitude > point.latitude)) &&
          (point.longitude <
              (b.longitude - a.longitude) *
                      (point.latitude - a.latitude) /
                      (b.latitude - a.latitude) +
                  a.longitude)) {
        intersectCount++;
      }
    }
    return (intersectCount % 2) == 1;
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final languageNotifier = ref.read(languageProvider.notifier);
    final isAr = ref.watch(languageProvider).isRTL;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: isDark ? scheme.surface : Colors.white,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight + 2),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kGradStart, kGradMiddle, kGradEnd],
              ),
              boxShadow: [
                BoxShadow(
                  color: kGradStart.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    _appBarButton(
                      icon: isAr
                          ? Icons.arrow_forward_ios_rounded
                          : Icons.arrow_back_ios_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            languageNotifier.t("myAddress.WhereAmI"),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Row(
                            children: [
                              Text(
                                languageNotifier.t('home.municipality'),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.white.withValues(alpha: 0.60),
                                ),
                              ),
                              if (_totalPolygons > 0) ...[
                                Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  width: 3,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.40),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Text(
                                  isAr
                                      ? '$_totalPolygons قطعة'
                                      : '$_totalPolygons plots',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.white.withValues(alpha: 0.60),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    PopupMenuButton<MapProvider>(
                      onSelected: (v) {
                        HapticFeedback.selectionClick();
                        setState(() => _provider = v);
                      },
                      color: isDark
                          ? scheme.surfaceContainerHigh
                          : Colors.white,
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      offset: const Offset(0, 48),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.layers_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _provider.name[0].toUpperCase() +
                                  _provider.name.substring(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                      itemBuilder: (_) => [
                        _menuItem(
                          MapProvider.google,
                          Icons.map_rounded,
                          languageNotifier.t("lblGoogleMap"),
                          isDark,
                          scheme,
                        ),
                        _menuItem(
                          MapProvider.mapbox,
                          Icons.satellite_alt_rounded,
                          languageNotifier.t("lblMapbox"),
                          isDark,
                          scheme,
                        ),
                        _menuItem(
                          MapProvider.leaflet,
                          Icons.travel_explore_rounded,
                          languageNotifier.t("lblLeafletMap"),
                          isDark,
                          scheme,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: Stack(
          children: [
            Positioned.fill(child: _buildMap()),
            if (_isLoadingLocation)
              Positioned(top: 0, left: 0, right: 0, child: _buildLoadingView()),
            if (_hasError)
              Positioned(
                left: 16,
                right: 16,
                bottom: 20,
                child: _buildErrorView(isDark, scheme),
              ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // APPBAR / MENU HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _appBarButton({required IconData icon, required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Icon(icon, color: Colors.white, size: 16),
        ),
      );

  PopupMenuItem<MapProvider> _menuItem(
    MapProvider value,
    IconData icon,
    String label,
    bool isDark,
    ColorScheme scheme,
  ) => PopupMenuItem(
    value: value,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _provider == value
                  ? kGradMiddle.withValues(alpha: 0.12)
                  : (isDark
                        ? scheme.surfaceContainerHighest
                        : const Color(0xFFF5F5F5)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 16,
              color: _provider == value
                  ? kGradMiddle
                  : (isDark ? scheme.onSurfaceVariant : kText2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: _provider == value
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: _provider == value
                    ? kGradMiddle
                    : (isDark ? scheme.onSurface : kText1),
              ),
            ),
          ),
          if (_provider == value)
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: kGradMiddle.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 14,
                color: kGradMiddle,
              ),
            ),
        ],
      ),
    ),
  );

  // ══════════════════════════════════════════════════════════════════════════
  // LOADING / ERROR VIEWS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLoadingView() => IgnorePointer(
    child: LinearProgressIndicator(
      minHeight: 3,
      color: kGradMiddle,
      backgroundColor: Colors.transparent,
    ),
  );

  Widget _buildErrorView(bool isDark, ColorScheme scheme) => Material(
    elevation: 6,
    color: isDark ? scheme.surfaceContainerHigh : Colors.white,
    borderRadius: BorderRadius.circular(14),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.location_off_rounded, color: Color(0xFFDC2626)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ref.read(languageProvider.notifier).t('map.locationFailed'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? scheme.onSurface : kText1,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _isLoadingLocation = true;
                _hasError = false;
              });
              loadCurrentPolygon();
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(ref.read(languageProvider.notifier).t('common.retry')),
          ),
        ],
      ),
    ),
  );
}

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
