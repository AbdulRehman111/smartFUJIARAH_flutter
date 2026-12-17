import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart';

enum MapProvider { mapbox, leaflet, google }

class SearchPlotMap extends ConsumerStatefulWidget {
  final String kmlUrl;

  const SearchPlotMap({super.key, required this.kmlUrl});

  @override
  ConsumerState<SearchPlotMap> createState() => _SearchPlotMapState();
}

class _SearchPlotMapState extends ConsumerState<SearchPlotMap> {
  final MapController _mapController = MapController();

  List<Polygon> _polygons = [];
  List<_PlotPolygon> _plots = [];

  bool _isLoading = true;

  // ✅ MAP SWITCH STATES
  MapProvider _provider = MapProvider.mapbox;
  bool _isSatellite = false;
  bool _isDarkMap = false;
  final String mapboxURLDark = AppConfig.mapboxUrlDarkMap;
  final String leafletMap = AppConfig.leafletStreetMap;
  final String googleMap = AppConfig.googleMap;
  final String mapboxSatellite = AppConfig.mapboxSatellite;
  final String leafletSatellite = AppConfig.leafletSatellite;
  final String googleSatellite = AppConfig.googleSatellite;

  final String mapboxURL = AppConfig.mapboxUrlMap;
  final String mapboxkey = AppConfig.mapboxAccessToken;
  final String appPackageName = AppConfig.appPackageName;
  final String leafletStreetMap = AppConfig.leafletStreetMap;
  @override
  void initState() {
    super.initState();
    _loadKML();
  }

  Future<void> _loadKML() async {
    try {
      final res = await http.get(Uri.parse(widget.kmlUrl));
      if (res.statusCode != 200) return;

      final xmlDoc = XmlDocument.parse(res.body);
      final placemarks = xmlDoc.findAllElements('Placemark');

      List<Polygon> polygons = [];
      List<_PlotPolygon> plots = [];

      for (var placemark in placemarks) {
        final desc = placemark.getElement('description')?.innerText ?? "";

        final coordsText = placemark
            .findAllElements('coordinates')
            .map((e) => e.innerText)
            .join();

        final points = _parseCoordinates(coordsText);
        if (points.isEmpty) continue;

        polygons.add(
          Polygon(
            points: points,
            color: Colors.teal.withValues(alpha: 0.4),
            borderColor: Colors.red,
            borderStrokeWidth: 2,
          ),
        );

        plots.add(
          _PlotPolygon(
            id: DateTime.now().toString(),
            points: points,
            description: desc,
          ),
        );
      }

      setState(() {
        _polygons = polygons;
        _plots = plots;
        _isLoading = false;
      });

      _fitBounds();
    } catch (e) {
      debugPrint("KML Error: $e");
    }
  }

  List<LatLng> _parseCoordinates(String coordsText) {
    return coordsText
        .split(RegExp(r'\s+'))
        .map((c) {
          final p = c.split(',');
          if (p.length < 2) return null;
          return LatLng(double.tryParse(p[1]) ?? 0, double.tryParse(p[0]) ?? 0);
        })
        .whereType<LatLng>()
        .toList();
  }

  void _fitBounds() {
    if (_plots.isEmpty) return;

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

    final bounds = LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng));

    Future.delayed(const Duration(milliseconds: 300), () {
      _mapController.fitCamera(
        CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(40)),
      );
    });
  }

  // =========================
  // TILE SWITCH
  // =========================
  String getTileUrl() {
    switch (_provider) {
      case MapProvider.mapbox:
        return _isDarkMap ? "$mapboxURLDark$mapboxkey" : "$mapboxURL$mapboxkey";

      case MapProvider.leaflet:
        return leafletMap;

      case MapProvider.google:
        return googleMap;
    }
  }

  String getActiveTileUrl() {
    switch (_provider) {
      case MapProvider.mapbox:
        if (_isSatellite) {
          return "$mapboxSatellite$mapboxkey";
        }

        if (_isDarkMap) {
          return "$mapboxURLDark$mapboxkey";
        }

        return "$mapboxURL$mapboxkey";

      case MapProvider.leaflet:
        return _isSatellite ? leafletSatellite : leafletMap;

      case MapProvider.google:
        return _isSatellite ? googleSatellite : googleMap;
    }
  }

  String getSatelliteTileUrl() {
    switch (_provider) {
      case MapProvider.mapbox:
        return "$mapboxSatellite$mapboxkey";

      case MapProvider.leaflet:
        return leafletStreetMap;

      case MapProvider.google:
        return googleMap;
    }
  }

  void _onTap(LatLng tap) {
    for (final p in _plots) {
      if (_pointInPolygon(tap, p.points)) {
        _showBottomSheet(p.description, tap);
        break;
      }
    }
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

  void _showBottomSheet(String desc, LatLng tapLocation) {
    final languageNotifier = ref.read(languageProvider.notifier);
    final languageState = ref.read(languageProvider);
    final clean = html_parser.parse(desc).body?.text ?? "";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.4,
          minChildSize: 0.3,
          maxChildSize: 0.8,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: Column(
                children: [
                  // 🔥 Handle bar
                  Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 10),
                    width: 50,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),

                  // 🔥 Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on, color: Colors.red),
                        const SizedBox(width: 8),
                        Text(
                          languageNotifier.t("myAddress.landInformation"),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(),

                  // 🔥 Content
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Text(
                          clean.isEmpty
                              ? "No information available for this plot."
                              : clean,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 🔥 Action buttons (sticky bottom)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          offset: Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final url = getDirectionsUrl(
                                latitude: tapLocation.latitude,
                                longitude: tapLocation.longitude,
                              );
                              launchUrl(
                                Uri.parse(url),
                                mode: LaunchMode.externalApplication,
                              );
                            },
                            icon: const Icon(Icons.directions),
                            label: Text(
                              languageNotifier.t("myAddress.showDirection"),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.teal,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final text = getShareText(
                                languageState.isRTL,
                                tapLocation.latitude,
                                tapLocation.longitude,
                              );
                              Share.share(text);
                            },
                            icon: const Icon(Icons.share),
                            label: Text(
                              languageNotifier.t("myAddress.shareLocation"),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageNotifier = ref.read(languageProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(languageNotifier.t("lblFujairahMap")),
        actions: [
          IconButton(
            icon: Icon(_isSatellite ? Icons.satellite : Icons.map),
            onPressed: () => setState(() => _isSatellite = !_isSatellite),
          ),
          IconButton(
            icon: Icon(_isDarkMap ? Icons.dark_mode : Icons.light_mode),
            onPressed: () => setState(() => _isDarkMap = !_isDarkMap),
          ),
          PopupMenuButton<MapProvider>(
            onSelected: (v) => setState(() => _provider = v),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: MapProvider.mapbox,
                child: Text(languageNotifier.t("lblMapbox")),
              ),
              PopupMenuItem(
                value: MapProvider.leaflet,
                child: Text(languageNotifier.t("lblLeafletMap")),
              ),
              PopupMenuItem(
                value: MapProvider.google,
                child: Text(languageNotifier.t("lblGoogleMap")),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(25.2660, 56.3520),
                initialZoom: 15,
                onTap: (_, point) => _onTap(point),
              ),
              children: [
                TileLayer(
                  urlTemplate: getActiveTileUrl(),
                  userAgentPackageName: appPackageName,
                  tileProvider: FMTCTileProvider(
                    stores: const {
                      'mapStore': BrowseStoreStrategy.readUpdateCreate,
                    },
                  ),
                ),
                PolygonLayer(polygons: _polygons),
              ],
            ),
    );
  }
}

class _PlotPolygon {
  final String id;
  final List<LatLng> points;
  final String description;

  _PlotPolygon({
    required this.id,
    required this.points,
    required this.description,
  });
}
