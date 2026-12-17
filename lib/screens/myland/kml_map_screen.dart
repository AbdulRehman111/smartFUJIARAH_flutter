import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmap;
import 'package:html/parser.dart' as html_parser;
import 'package:html_unescape/html_unescape.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/providers/myland/confirm_from_kml_land_reservation_provider.dart';
import 'package:smartfujairah/providers/myland/land_reservation_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:xml/xml.dart' as xml;

enum MapProvider { mapbox, leaflet, google }

class KmlMapScreen extends ConsumerStatefulWidget {
  final String kmlUrl;
  final String reservationCode;
  final bool simulator;

  const KmlMapScreen({
    super.key,
    required this.kmlUrl,
    required this.reservationCode,
    required this.simulator,
  });

  @override
  ConsumerState<KmlMapScreen> createState() => _KmlMapScreenState();
}

class _KmlMapScreenState extends ConsumerState<KmlMapScreen>
    with SingleTickerProviderStateMixin {
  final MapController mapController = MapController();
  gmap.GoogleMapController? _googleMapController;
  late AnimationController _pulseController;

  bool _isLoading = true;
  bool _isSatellite = false;
  bool _is3DMode = false;
  bool _hasError = false;
  bool _isDarkMap = false;

  List<_PlotPolygon> _plots = [];
  List<Polygon> _polygons = [];

  MapProvider _provider = MapProvider.google;

  final String mapboxURLDark = AppConfig.mapboxUrlDarkMap;
  final String leafletMap = AppConfig.leafletStreetMap;
  final String googleMap = AppConfig.googleMap;
  final String mapboxSatellite = AppConfig.mapboxSatellite;
  final String leafletSatellite = AppConfig.leafletSatellite;
  final String googleSatellite = AppConfig.googleSatellite;
  final String mapboxURL = AppConfig.mapboxUrlMap;
  final String mapboxkey = AppConfig.mapboxAccessToken;
  final String appPackageName = AppConfig.appPackageName;

  int _availableCount = 0;
  int _soldCount = 0;
  int _unavailableCount = 0;

  // ── Google Maps clean style ──────────────────────────────────────────────
  static const String _mapStyleLight = '''
[
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"labels","stylers":[{"visibility":"simplified"}]},
  {"featureType":"water","elementType":"geometry.fill","stylers":[{"color":"#4FC3F7"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"lightness":30}]}
]
''';

  static const String _mapStyleDark = '''
[
  {"elementType":"geometry","stylers":[{"color":"#212121"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#757575"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#212121"}]},
  {"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#757575"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry.fill","stylers":[{"color":"#2c2c2c"}]},
  {"featureType":"road","elementType":"labels.text.fill","stylers":[{"color":"#8a8a8a"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#3c3c3c"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#000000"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#3d3d3d"}]}
]
''';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _loadKml();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _googleMapController?.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DATA LOADING
  // ══════════════════════════════════════════════════════════════════════════
  Future<void> _loadKml() async {
    try {
      final res = await http.get(Uri.parse(widget.kmlUrl));
      if (res.statusCode == 200) {
        final xmlDoc = xml.XmlDocument.parse(utf8.decode(res.bodyBytes));
        _parseKml(xmlDoc);
      } else {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    } catch (e) {
      debugPrint("KML Error: $e");
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  void _parseKml(xml.XmlDocument xmlDoc) {
    final placemarks = xmlDoc.findAllElements('Placemark');

    List<Polygon> polygons = [];
    List<_PlotPolygon> plots = [];
    final unescape = HtmlUnescape();
    int index = 0;
    int available = 0;
    int sold = 0;
    int unavailable = 0;

    for (final placemark in placemarks) {
      final raw = placemark.findElements('description').isNotEmpty
          ? placemark.findElements('description').first.innerText
          : '';
      final styleUrl = placemark.findElements('styleUrl').isNotEmpty
          ? placemark.findElements('styleUrl').first.innerText
          : '';
      final description = unescape.convert(raw);

      final isAvailable =
          description.isNotEmpty &&
          !description.toLowerCase().contains('no information available');

      final isSold = styleUrl.contains('PolyStyleSold');

      final coordsText = placemark
          .findAllElements('coordinates')
          .map((e) => e.innerText)
          .join();

      final points = _parseCoordinates(coordsText);
      if (points.isEmpty) continue;

      final details = _parsePlotDetails(description);
      Color fillColor;
      Color borderColor;

      if (isSold) {
        fillColor = Colors.amber.withValues(alpha: 0.45);
        borderColor = Colors.amber.shade700;
        sold++;
      } else if (isAvailable) {
        fillColor = const Color(0xFF059669).withValues(alpha: 0.35);
        borderColor = const Color(0xFF059669);
        available++;
      } else {
        fillColor = Colors.grey.withValues(alpha: 0.25);
        borderColor = Colors.grey;
        unavailable++;
      }

      polygons.add(
        Polygon(
          points: points,
          color: fillColor,
          borderColor: borderColor,
          borderStrokeWidth: 2,
        ),
      );

      plots.add(
        _PlotPolygon(
          id: "plot_$index",
          points: points,
          description: description,
          isAvailable: isAvailable,
          isSold: isSold,
          details: details,
        ),
      );

      index++;
    }

    setState(() {
      _polygons = polygons;
      _plots = plots;
      _availableCount = available;
      _soldCount = sold;
      _unavailableCount = unavailable;
      _isLoading = false;
    });

    _fitBounds();
  }

  Map<String, String> _parsePlotDetails(String raw) {
    final doc = html_parser.parse(raw);
    final unescape = HtmlUnescape();

    final body = doc.body;
    if (body == null) return {};

    String cleanText(String t) => unescape.convert(t).trim();

    String getValueByLabel(bool Function(String label) match) {
      final all = body.querySelectorAll('div');

      bool isLabel(String t) {
        final s = t.toLowerCase();
        return s.contains("plot") ||
            s.contains("block") ||
            s.contains("area") ||
            s.contains("size") ||
            s.contains("land") ||
            s.contains("floor") ||
            s.contains("رقم") ||
            s.contains("رمز") ||
            s.contains("المساحة") ||
            s.contains("نوع") ||
            s.contains("الأدوار");
      }

      for (int i = 0; i < all.length; i++) {
        final current = cleanText(all[i].text);
        if (!match(current)) continue;

        final parent = all[i].parent;
        if (parent != null) {
          final siblings = parent.children;
          if (siblings.length >= 2) {
            for (final sib in siblings) {
              final t = cleanText(sib.text);
              if (t != current && t.isNotEmpty && !isLabel(t)) return t;
            }
          }
        }

        if (i + 1 < all.length) {
          final next = cleanText(all[i + 1].text);
          if (next.isNotEmpty && !isLabel(next)) return next;
        }
      }

      return "-";
    }

    return {
      "scheme": body.querySelector('div div')?.text.trim() ?? "-",
      "plot_id": getValueByLabel(
        (l) => l.trim() == "رقم القطعة" || l.trim() == "Plot ID",
      ),
      "plot_code": getValueByLabel(
        (l) => l.trim() == "رمز القطعة" || l.trim() == "Plot Code",
      ),
      "plot_area": getValueByLabel(
        (l) => l.trim() == "المساحة" || l.trim() == "Plot Area",
      ),
      "block_code": getValueByLabel(
        (l) => l.trim() == "Block Code" || l.trim() == "رمز الحوض",
      ),
      "plot_size": getValueByLabel(
        (l) => l.trim() == "Plot Size" || l.trim() == "مساحة القطعة",
      ),
      "land_use": getValueByLabel(
        (l) => l.trim() == "Land Use" || l.trim() == "نوع القطعة",
      ),
      "floor_allow": getValueByLabel(
        (l) => l.trim() == "Floor Allow" || l.trim() == "الأدوار المصرحة",
      ),
    };
  }

  List<LatLng> _parseCoordinates(String coordsText) {
    final list = coordsText.split(RegExp(r'\s+'));
    return list
        .map((c) {
          final p = c.split(',');
          if (p.length < 2) return null;
          return LatLng(double.tryParse(p[1]) ?? 0, double.tryParse(p[0]) ?? 0);
        })
        .whereType<LatLng>()
        .toList();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // TILE URLS
  // ══════════════════════════════════════════════════════════════════════════
  String getTileUrl() {
    if (_isDarkMap) {
      return "$mapboxURLDark$mapboxkey";
    }
    switch (_provider) {
      case MapProvider.mapbox:
        return "$mapboxURL$mapboxkey";
      case MapProvider.leaflet:
        return leafletMap;
      case MapProvider.google:
        return googleMap;
    }
  }

  String getSatelliteTileUrl() {
    switch (_provider) {
      case MapProvider.mapbox:
        return "$mapboxSatellite$mapboxkey";
      case MapProvider.leaflet:
        return leafletSatellite;
      case MapProvider.google:
        return googleSatellite;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // MAP HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  void _fitBounds() {
    if (_plots.isEmpty || !mounted) return;

    double minLat = _plots.first.points.first.latitude;
    double minLng = _plots.first.points.first.longitude;
    double maxLat = minLat;
    double maxLng = minLng;

    for (final p in _plots) {
      for (final pt in p.points) {
        minLat = min(minLat, pt.latitude);
        minLng = min(minLng, pt.longitude);
        maxLat = max(maxLat, pt.latitude);
        maxLng = max(maxLng, pt.longitude);
      }
    }

    if (_provider == MapProvider.google && _googleMapController != null) {
      _googleMapController!.animateCamera(
        gmap.CameraUpdate.newLatLngBounds(
          gmap.LatLngBounds(
            southwest: gmap.LatLng(minLat, minLng),
            northeast: gmap.LatLng(maxLat, maxLng),
          ),
          40,
        ),
      );
    } else {
      final bounds = LatLngBounds(
        LatLng(minLat, minLng),
        LatLng(maxLat, maxLng),
      );
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        mapController.fitCamera(
          CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(40)),
        );
      });
    }
  }

  gmap.LatLng _getCenter() {
    if (_plots.isEmpty) return const gmap.LatLng(25.2660, 56.3520);
    double lat = 0, lng = 0;
    int count = 0;
    for (final p in _plots) {
      for (final pt in p.points) {
        lat += pt.latitude;
        lng += pt.longitude;
        count++;
      }
    }
    return gmap.LatLng(lat / count, lng / count);
  }

  void _toggle3D() {
    HapticFeedback.mediumImpact();
    setState(() => _is3DMode = !_is3DMode);
    _googleMapController?.animateCamera(
      gmap.CameraUpdate.newCameraPosition(
        gmap.CameraPosition(
          target: _getCenter(),
          zoom: 16,
          tilt: _is3DMode ? 60 : 0,
          bearing: _is3DMode ? 45 : 0,
        ),
      ),
    );
  }

  void _resetCamera() {
    HapticFeedback.lightImpact();
    setState(() => _is3DMode = false);
    _googleMapController?.animateCamera(
      gmap.CameraUpdate.newCameraPosition(
        gmap.CameraPosition(
          target: _getCenter(),
          zoom: 15,
          tilt: 0,
          bearing: 0,
        ),
      ),
    );
  }

  Set<gmap.Polygon> _buildGooglePolygons() {
    final Set<gmap.Polygon> gPolygons = {};
    for (int i = 0; i < _plots.length; i++) {
      final plot = _plots[i];
      Color fillColor;
      Color borderColor;

      if (plot.isSold) {
        fillColor = Colors.amber.withValues(alpha: 0.45);
        borderColor = Colors.amber.shade700;
      } else if (plot.isAvailable) {
        fillColor = const Color(0xFF059669).withValues(alpha: 0.35);
        borderColor = const Color(0xFF059669);
      } else {
        fillColor = Colors.grey.withValues(alpha: 0.25);
        borderColor = Colors.grey;
      }

      gPolygons.add(
        gmap.Polygon(
          polygonId: gmap.PolygonId(plot.id),
          points: plot.points
              .map((p) => gmap.LatLng(p.latitude, p.longitude))
              .toList(),
          fillColor: fillColor,
          strokeColor: borderColor,
          strokeWidth: 2,
          consumeTapEvents: true,
          onTap: () => _openBottomSheet(plot),
        ),
      );
    }
    return gPolygons;
  }

  void _onMapTap(LatLng tap) {
    _PlotPolygon? found;
    for (final p in _plots) {
      if (_pointInPolygon(tap, p.points)) {
        found = p;
        break;
      }
    }
    if (found != null) _openBottomSheet(found);
  }

  bool _pointInPolygon(LatLng point, List<LatLng> polygon) {
    bool inside = false;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final xi = polygon[i].longitude;
      final yi = polygon[i].latitude;
      final xj = polygon[j].longitude;
      final yj = polygon[j].latitude;

      final intersect =
          ((yi > point.latitude) != (yj > point.latitude)) &&
          (point.longitude <
              (xj - xi) * (point.latitude - yi) / (yj - yi) + xi);

      if (intersect) inside = !inside;
    }
    return inside;
  }

  double _calcArea(List<LatLng> points) {
    if (points.length < 3) return 0;
    double area = 0;
    for (int i = 0; i < points.length; i++) {
      final j = (i + 1) % points.length;
      area += points[i].longitude * points[j].latitude;
      area -= points[j].longitude * points[i].latitude;
    }
    return (area.abs() / 2) * 111319.9 * 111319.9;
  }

  String _formatArea(double sqMeters) {
    final t = ref.read(languageProvider.notifier);
    if (sqMeters > 10000) {
      final ha = sqMeters / 10000;
      return '${ha.toStringAsFixed(2)} ${t.t('land.hectareUnit')}';
    }
    return '${sqMeters.toStringAsFixed(0)} ${t.t('land.sqmUnit')}';
  }

  // ══════════════════════════════════════════════════════════════════════════
  // BOTTOM SHEET
  // ══════════════════════════════════════════════════════════════════════════
  void _openBottomSheet(_PlotPolygon plot) {
    final d = plot.details;
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = ref.read(languageProvider).isRTL;

    final area = _calcArea(plot.points);
    final vertexCount = plot.points.length;

    final Color statusColor;
    final String statusText;
    final IconData statusIcon;
    if (plot.isSold) {
      statusColor = Colors.amber.shade700;
      statusText = t.t('kmlMap.sold');
      statusIcon = Icons.sell_rounded;
    } else if (plot.isAvailable) {
      statusColor = const Color(0xFF059669);
      statusText = t.t('kmlMap.available');
      statusIcon = Icons.check_circle_rounded;
    } else {
      statusColor = Colors.grey;
      statusText = t.t('kmlMap.unavailable');
      statusIcon = Icons.block_rounded;
    }

    HapticFeedback.mediumImpact();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.90,
          ),
          decoration: BoxDecoration(
            color: isDark ? scheme.surfaceContainerHigh : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.50 : 0.16),
                blurRadius: 32,
                offset: const Offset(0, -10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Gradient header ──────────────────────────────────────
              Container(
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
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.7),
                              width: 2.5,
                            ),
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
                                t.t('kmlMap.plotDetails'),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                d["scheme"] ?? "-",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: statusColor.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: statusColor,
                                  boxShadow: [
                                    BoxShadow(
                                      color: statusColor.withValues(alpha: 0.5),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                statusText,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: plot.isSold
                                      ? Colors.amber.shade200
                                      : (plot.isAvailable
                                            ? const Color(0xFF6EE7B7)
                                            : Colors.white.withValues(
                                                alpha: 0.7,
                                              )),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Body ──────────────────────────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Hero stats
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: isDark
                              ? scheme.surfaceContainerHighest.withValues(
                                  alpha: 0.5,
                                )
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isDark
                                ? scheme.outlineVariant.withValues(alpha: 0.2)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _heroStatTile(
                                icon: Icons.square_foot_rounded,
                                label: t.t('map.area'),
                                value:
                                    d["plot_area"] != null &&
                                        d["plot_area"] != "-"
                                    ? '${d["plot_area"]} ${t.t('land.sqmUnit')}'
                                    : _formatArea(area),
                                color: const Color(0xFF2563EB),
                                isDark: isDark,
                                scheme: scheme,
                              ),
                            ),
                            _statDivider(isDark, scheme),
                            Expanded(
                              child: _heroStatTile(
                                icon: Icons.hexagon_outlined,
                                label: t.t('map.vertices'),
                                value: '$vertexCount',
                                color: const Color(0xFF7C3AED),
                                isDark: isDark,
                                scheme: scheme,
                              ),
                            ),
                            _statDivider(isDark, scheme),
                            Expanded(
                              child: _heroStatTile(
                                icon: statusIcon,
                                label: t.t('map.status'),
                                value: statusText,
                                color: statusColor,
                                isDark: isDark,
                                scheme: scheme,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      _sectionHeader(
                        icon: Icons.article_rounded,
                        label: t.t('map.plotDetails'),
                        count: 7,
                        isDark: isDark,
                        scheme: scheme,
                      ),
                      const SizedBox(height: 10),
                      _buildDetailsCard(d, t, isDark, scheme),

                      const SizedBox(height: 18),

                      if (plot.points.isNotEmpty) ...[
                        _sectionHeader(
                          icon: Icons.my_location_rounded,
                          label: t.t('map.location'),
                          isDark: isDark,
                          scheme: scheme,
                        ),
                        const SizedBox(height: 10),
                        _buildCoordsCard(
                          plot.points.first,
                          isAr,
                          isDark,
                          scheme,
                        ),
                        const SizedBox(height: 18),
                      ],
                    ],
                  ),
                ),
              ),

              // ── Action buttons ──────────────────────────────────────────
              if (widget.reservationCode.isNotEmpty)
                Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    10,
                    20,
                    MediaQuery.of(context).padding.bottom + 14,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? scheme.surfaceContainerHigh : Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? scheme.outlineVariant.withValues(alpha: 0.15)
                            : const Color(0xFFF1F5F9),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _sheetActionBtn(
                          icon: Icons.bookmark_add_rounded,
                          label: t.t('kmlMap.reserve'),
                          gradient: plot.isAvailable
                              ? const LinearGradient(
                                  colors: [kGradStart, kGradMiddle],
                                )
                              : null,
                          enabled: plot.isAvailable,
                          scheme: scheme,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(reservationProvider.notifier)
                                .submitRequest(
                                  context: sheetContext,
                                  parentContext: context,
                                  plotID: d["plot_id"] ?? "",
                                  reserveStatus: "RESERVED",
                                  isSimulator: widget.simulator,
                                  language: ref
                                      .watch(languageProvider)
                                      .languageCode,
                                  reservationCode: widget.reservationCode,
                                  ref: ref,
                                  onSuccessRefresh: () async {
                                    await ref
                                        .read(landReservationProvider.notifier)
                                        .loadUserPlots();
                                  },
                                );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _sheetActionBtn(
                          icon: Icons.check_circle_rounded,
                          label: t.t('kmlMap.confirm'),
                          gradient: plot.isAvailable
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFF059669),
                                    Color(0xFF10B981),
                                  ],
                                )
                              : null,
                          enabled: plot.isAvailable,
                          scheme: scheme,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(reservationProvider.notifier)
                                .submitRequest(
                                  context: sheetContext,
                                  parentContext: context,
                                  plotID: d["plot_id"] ?? "",
                                  reserveStatus: "PURCHASEREQUEST",
                                  isSimulator: widget.simulator,
                                  language: ref
                                      .watch(languageProvider)
                                      .languageCode,
                                  reservationCode: widget.reservationCode,
                                  ref: ref,
                                  onSuccessRefresh: () async {
                                    await ref
                                        .read(landReservationProvider.notifier)
                                        .loadUserPlots();
                                  },
                                );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SHEET SUB-WIDGETS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _statDivider(bool isDark, ColorScheme scheme) => Container(
    width: 1,
    height: 48,
    color: isDark
        ? scheme.outlineVariant.withValues(alpha: 0.2)
        : const Color(0xFFE2E8F0),
  );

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
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 8),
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
              fontSize: 10,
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

  Widget _buildDetailsCard(
    Map<String, String> d,
    LanguageNotifier t,
    bool isDark,
    ColorScheme scheme,
  ) {
    final fields = [
      _FieldDef(t.t('kmlMap.plotId'), d["plot_id"], Icons.tag_rounded),
      _FieldDef(t.t('kmlMap.plotCode'), d["plot_code"], Icons.qr_code_rounded),
      _FieldDef(
        t.t('kmlMap.area'),
        _appendUnit(d["plot_area"], "m²"),
        Icons.square_foot_rounded,
      ),
      _FieldDef(
        t.t('kmlMap.blockCode'),
        d["block_code"],
        Icons.grid_view_rounded,
      ),
      _FieldDef(t.t('kmlMap.size'), d["plot_size"], Icons.straighten_rounded),
      _FieldDef(t.t('kmlMap.landUse'), d["land_use"], Icons.category_rounded),
      _FieldDef(
        t.t('kmlMap.floorAllow'),
        d["floor_allow"],
        Icons.layers_rounded,
      ),
    ];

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
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 1),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: kGradMiddle.withValues(
                          alpha: isDark ? 0.12 : 0.08,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        fields[i].icon,
                        size: 14,
                        color: kGradMiddle.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fields[i].label.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? scheme.onSurfaceVariant.withValues(
                                      alpha: 0.7,
                                    )
                                  : kText2.withValues(alpha: 0.7),
                              letterSpacing: 0.8,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _safeValue(fields[i].value),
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
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCoordsCard(
    LatLng point,
    bool isAr,
    bool isDark,
    ColorScheme scheme,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kGradMiddle.withValues(alpha: isDark ? 0.10 : 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: kGradMiddle.withValues(alpha: isDark ? 0.22 : 0.12),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _coordTile(
                  label: Translations.get('map.latitude', isAr ? 'ar' : 'en'),
                  value: point.latitude.toStringAsFixed(6),
                  icon: Icons.north_rounded,
                  isDark: isDark,
                  scheme: scheme,
                ),
              ),
              Container(
                width: 1,
                height: 40,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                color: kGradMiddle.withValues(alpha: 0.15),
              ),
              Expanded(
                child: _coordTile(
                  label: Translations.get('map.longitude', isAr ? 'ar' : 'en'),
                  value: point.longitude.toStringAsFixed(6),
                  icon: Icons.east_rounded,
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
                ClipboardData(text: '${point.latitude}, ${point.longitude}'),
              );
              HapticFeedback.lightImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    Translations.get('map.copied', isAr ? 'ar' : 'en'),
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
                color: kGradMiddle.withValues(alpha: isDark ? 0.12 : 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: kGradMiddle.withValues(alpha: isDark ? 0.20 : 0.12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.copy_rounded, size: 13, color: kGradMiddle),
                  const SizedBox(width: 6),
                  Text(
                    Translations.get('map.copyCoordinates', isAr ? 'ar' : 'en'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: kGradMiddle,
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
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: kGradMiddle.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 12, color: kGradMiddle),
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

  Widget _sheetActionBtn({
    required IconData icon,
    required String label,
    required LinearGradient? gradient,
    required bool enabled,
    required ColorScheme scheme,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: enabled ? gradient : null,
          color: enabled ? null : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          boxShadow: enabled && gradient != null
              ? [
                  BoxShadow(
                    color: gradient.colors.first.withValues(alpha: 0.30),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: enabled ? Colors.white : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: enabled ? Colors.white : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _safeValue(String? v) =>
      (v == null || v.trim().isEmpty || v.trim() == "-") ? "N/A" : v;

  String _appendUnit(String? v, String unit) {
    if (v == null || v.trim().isEmpty || v.trim() == "-") return "N/A";
    if (v.contains(unit)) return v;
    return '$v $unit';
  }

  // ══════════════════════════════════════════════════════════════════════════
  // LEGEND
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLegend(bool isAr, bool isDark, ColorScheme scheme) {
    final t = ref.read(languageProvider.notifier);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh.withValues(alpha: 0.95)
            : Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? scheme.outlineVariant.withValues(alpha: 0.3)
              : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.08),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _legendRow(
            color: const Color(0xFF059669),
            label: t.t('kmlMap.available'),
            count: _availableCount,
            isDark: isDark,
            scheme: scheme,
          ),
          const SizedBox(height: 6),
          _legendRow(
            color: Colors.amber.shade700,
            label: t.t('kmlMap.sold'),
            count: _soldCount,
            isDark: isDark,
            scheme: scheme,
          ),
          const SizedBox(height: 6),
          _legendRow(
            color: Colors.grey,
            label: t.t('kmlMap.unavailable'),
            count: _unavailableCount,
            isDark: isDark,
            scheme: scheme,
          ),
        ],
      ),
    );
  }

  Widget _legendRow({
    required Color color,
    required String label,
    required int count,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 10,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.30),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: color, width: 1.5),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: isDark ? scheme.onSurface : kText1,
          ),
        ),
        if (count > 0) ...[
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.15 : 0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // MAP CONTROL BUTTONS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _mapControlBtn({
    required IconData icon,
    required String label,
    required bool isActive,
    required bool isDark,
    required ColorScheme scheme,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? kGradMiddle
              : (isDark
                    ? scheme.surfaceContainerHigh.withValues(alpha: 0.92)
                    : Colors.white.withValues(alpha: 0.92)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive
                ? kGradMiddle
                : (isDark
                      ? scheme.outlineVariant.withValues(alpha: 0.3)
                      : const Color(0xFFE2E8F0)),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.10),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive
                  ? Colors.white
                  : (isDark ? scheme.onSurface : kText1),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: isActive
                    ? Colors.white
                    : (isDark ? scheme.onSurface : kText1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // HEADER / MENU HELPERS
  // ══════════════════════════════════════════════════════════════════════════
  Widget _headerBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }

  PopupMenuItem<MapProvider> _mapMenuItem(
    MapProvider value,
    String label,
    IconData icon,
    bool isDark,
    ColorScheme scheme,
  ) {
    final selected = _provider == value;
    return PopupMenuItem(
      value: value,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: selected
                    ? kGradMiddle.withValues(alpha: 0.12)
                    : (isDark
                          ? scheme.surfaceContainerHighest
                          : const Color(0xFFF5F5F5)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 16,
                color: selected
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
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? kGradMiddle
                      : (isDark ? scheme.onSurface : kText1),
                ),
              ),
            ),
            if (selected)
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
  }

  // ══════════════════════════════════════════════════════════════════════════
  // LOADING / ERROR
  // ══════════════════════════════════════════════════════════════════════════
  Widget _buildLoading(LanguageNotifier t, bool isDark, ColorScheme scheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (_, child) {
              final scale = 1.0 + (_pulseController.value * 0.08);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kGradStart, kGradMiddle, kGradEnd],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: kGradMiddle.withValues(
                          alpha: 0.20 + (_pulseController.value * 0.15),
                        ),
                        blurRadius: 24,
                        spreadRadius: 2,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            t.t('kmlMap.loading'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? scheme.onSurface : kText1,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            Translations.get(
              'common.pleaseWait',
              ref.read(languageProvider).isRTL ? 'ar' : 'en',
            ),
            style: TextStyle(
              fontSize: 13,
              color: isDark ? scheme.onSurfaceVariant : kText2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(LanguageNotifier t, bool isDark, ColorScheme scheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFDC2626).withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 36,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t.t('kmlMap.loadError'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: isDark ? scheme.onSurface : kText1,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.t('kmlMap.loadErrorHint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? scheme.onSurfaceVariant : kText2,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isLoading = true;
                  _hasError = false;
                });
                _loadKml();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: kGradMiddle.withValues(alpha: 0.3),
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
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      t.t('kmlMap.retry'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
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

  // ══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final languageState = ref.watch(languageProvider);
    final t = ref.read(languageProvider.notifier);
    final isArabic = languageState.isRTL;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            // ── Header bar ──────────────────────────────────────────────
            Container(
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
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      _headerBtn(
                        icon: isArabic
                            ? Icons.arrow_forward_ios_rounded
                            : Icons.arrow_back_ios_rounded,
                        onTap: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              t.t('kmlMap.title'),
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
                                  '${t.t('kmlMap.code')}: ${widget.reservationCode}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Colors.white.withValues(alpha: 0.55),
                                  ),
                                ),
                                if (_plots.isNotEmpty) ...[
                                  Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    width: 3,
                                    height: 3,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.40,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  Text(
                                    '${_plots.length} ${t.t('kmlMap.plots')}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.white.withValues(
                                        alpha: 0.55,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Dark mode toggle
                      _headerBtn(
                        icon: _isDarkMap
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _isDarkMap = !_isDarkMap);
                          // Apply dark style to Google Maps
                          if (_provider == MapProvider.google &&
                              _googleMapController != null) {
                            _googleMapController!.setMapStyle(
                              _isDarkMap ? _mapStyleDark : _mapStyleLight,
                            );
                          }
                        },
                      ),
                      const SizedBox(width: 6),
                      // Provider switcher
                      PopupMenuButton<MapProvider>(
                        icon: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.20),
                            ),
                          ),
                          child: const Icon(
                            Icons.layers_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        color: isDark
                            ? scheme.surfaceContainerHigh
                            : Colors.white,
                        elevation: 8,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        onSelected: (v) {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _provider = v;
                            _is3DMode = false;
                          });
                        },
                        itemBuilder: (_) => [
                          _mapMenuItem(
                            MapProvider.google,
                            'Google (3D)',
                            Icons.view_in_ar_rounded,
                            isDark,
                            scheme,
                          ),
                          _mapMenuItem(
                            MapProvider.mapbox,
                            'Mapbox',
                            Icons.map_rounded,
                            isDark,
                            scheme,
                          ),
                          _mapMenuItem(
                            MapProvider.leaflet,
                            'Leaflet',
                            Icons.public_rounded,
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

            // ── Map body ────────────────────────────────────────────────
            Expanded(
              child: _isLoading
                  ? _buildLoading(t, isDark, scheme)
                  : _hasError
                  ? _buildError(t, isDark, scheme)
                  : Stack(
                      children: [
                        // ── Map renderer ────────────────────────────
                        if (_provider == MapProvider.google)
                          gmap.GoogleMap(
                            initialCameraPosition: gmap.CameraPosition(
                              target: _getCenter(),
                              zoom: 15,
                              tilt: _is3DMode ? 60 : 0,
                              bearing: _is3DMode ? 45 : 0,
                            ),
                            mapType: _isSatellite
                                ? gmap.MapType.hybrid
                                : gmap.MapType.normal,
                            buildingsEnabled: true,
                            tiltGesturesEnabled: true,
                            rotateGesturesEnabled: true,
                            myLocationButtonEnabled: false,
                            zoomControlsEnabled: false,
                            mapToolbarEnabled: false,
                            polygons: _buildGooglePolygons(),
                            style: _isDarkMap ? _mapStyleDark : _mapStyleLight,
                            onMapCreated: (c) {
                              _googleMapController = c;
                              Future.delayed(
                                const Duration(milliseconds: 500),
                                () => _fitBounds(),
                              );
                            },
                          )
                        else
                          FlutterMap(
                            mapController: mapController,
                            options: MapOptions(
                              initialCenter: const LatLng(25.2660, 56.3520),
                              initialZoom: 15,
                              onTap: (tapPos, point) => _onMapTap(point),
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: _isSatellite
                                    ? getSatelliteTileUrl()
                                    : getTileUrl(),
                                userAgentPackageName: appPackageName,
                              ),
                              PolygonLayer(polygons: _polygons),
                            ],
                          ),

                        // ── Map controls (top-right) ────────────────
                        Positioned(
                          top: 12,
                          right: isArabic ? null : 12,
                          left: isArabic ? 12 : null,
                          child: Column(
                            children: [
                              // Satellite toggle
                              _mapControlBtn(
                                icon: _isSatellite
                                    ? Icons.satellite_alt_rounded
                                    : Icons.map_rounded,
                                label: _isSatellite
                                    ? t.t('map.satellite')
                                    : t.t('map.map'),
                                isActive: _isSatellite,
                                isDark: isDark,
                                scheme: scheme,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _isSatellite = !_isSatellite);
                                },
                              ),
                              const SizedBox(height: 8),

                              // 3D toggle (Google only)
                              if (_provider == MapProvider.google) ...[
                                _mapControlBtn(
                                  icon: Icons.view_in_ar_rounded,
                                  label: t.t('map.view3d'),
                                  isActive: _is3DMode,
                                  isDark: isDark,
                                  scheme: scheme,
                                  onTap: _toggle3D,
                                ),
                                const SizedBox(height: 8),

                                // Reset camera
                                if (_is3DMode)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _mapControlBtn(
                                      icon: Icons.restart_alt_rounded,
                                      label: t.t('map.reset'),
                                      isActive: false,
                                      isDark: isDark,
                                      scheme: scheme,
                                      onTap: _resetCamera,
                                    ),
                                  ),
                              ],

                              // Fit all
                              _mapControlBtn(
                                icon: Icons.crop_free_rounded,
                                label: t.t('map.fitAll'),
                                isActive: false,
                                isDark: isDark,
                                scheme: scheme,
                                onTap: () {
                                  HapticFeedback.lightImpact();
                                  _fitBounds();
                                },
                              ),
                            ],
                          ),
                        ),

                        // ── Legend (bottom-left) ─────────────────────
                        Positioned(
                          bottom: 16,
                          left: isArabic ? null : 12,
                          right: isArabic ? 12 : null,
                          child: _buildLegend(isArabic, isDark, scheme),
                        ),

                        // ── 3D mode badge (bottom center) ────────────
                        if (_is3DMode && _provider == MapProvider.google)
                          Positioned(
                            bottom: 16,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: kGradMiddle.withValues(alpha: 0.90),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: kGradMiddle.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.view_in_ar_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      ref
                                          .read(languageProvider.notifier)
                                          .t('map.mode3dActive'),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
}

// ══════════════════════════════════════════════════════════════════════════════
// DATA MODELS
// ══════════════════════════════════════════════════════════════════════════════
class _PlotPolygon {
  final List<LatLng> points;
  final String description;
  final bool isAvailable;
  final bool isSold;
  final String id;
  final Map<String, String> details;

  _PlotPolygon({
    required this.points,
    required this.description,
    required this.isAvailable,
    required this.isSold,
    required this.id,
    required this.details,
  });
}

class _FieldDef {
  final String label;
  final String? value;
  final IconData icon;

  _FieldDef(this.label, this.value, this.icon);
}
