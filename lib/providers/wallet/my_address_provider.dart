import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:xml/xml.dart' as xml;

import 'package:smartfujairah/models/land_plot_info.dart';
import 'package:smartfujairah/network/apis_services.dart';

final myAddressProvider =
    StateNotifierProvider<MyAddressNotifier, MyAddressState>(
      (ref) => MyAddressNotifier(),
    );

// ================= STATE =================
class MyAddressState {
  final List<Map<String, dynamic>> areas;
  final Map<String, List<String>> blocks;

  final String? selectedArea;
  final String? selectedBlock;

  final bool isLoading;
  final bool isLoadingAreas;
  final bool isLoadingBlocks;
  final bool isDetectingLocation;

  final String errorMessage;

  final LandPlotInfo? searchResult;
  final String? kmlUrl;
  final String? whereAmIKmlUrl;

  const MyAddressState({
    this.areas = const [],
    this.blocks = const {},
    this.selectedArea,
    this.selectedBlock,
    this.isLoading = false,
    this.isLoadingAreas = false,
    this.isLoadingBlocks = false,
    this.isDetectingLocation = false,
    this.errorMessage = '',
    this.searchResult,
    this.kmlUrl,
    this.whereAmIKmlUrl,
  });

  MyAddressState copyWith({
    List<Map<String, dynamic>>? areas,
    Map<String, List<String>>? blocks,
    String? selectedArea,
    String? selectedBlock,
    bool? isLoading,
    bool? isLoadingAreas,
    bool? isLoadingBlocks,
    bool? isDetectingLocation,
    String? errorMessage,
    LandPlotInfo? searchResult,
    bool clearSearchResult = false,
    String? kmlUrl,
    String? whereAmIKmlUrl,
  }) {
    return MyAddressState(
      areas: areas ?? this.areas,
      blocks: blocks ?? this.blocks,
      selectedArea: selectedArea ?? this.selectedArea,
      selectedBlock: selectedBlock ?? this.selectedBlock,
      isLoading: isLoading ?? this.isLoading,
      isLoadingAreas: isLoadingAreas ?? this.isLoadingAreas,
      isLoadingBlocks: isLoadingBlocks ?? this.isLoadingBlocks,
      isDetectingLocation: isDetectingLocation ?? this.isDetectingLocation,
      errorMessage: errorMessage ?? this.errorMessage,
      searchResult: clearSearchResult
          ? null
          : (searchResult ?? this.searchResult),
      kmlUrl: kmlUrl ?? this.kmlUrl,
      whereAmIKmlUrl: whereAmIKmlUrl,
    );
  }
}

// ================= NOTIFIER =================
class MyAddressNotifier extends StateNotifier<MyAddressState> {
  MyAddressNotifier() : super(const MyAddressState());

  void resetDropdown() {
    state = const MyAddressState(
      areas: [],
      blocks: {},
      selectedArea: null,
      selectedBlock: null,
      searchResult: null,
      kmlUrl: null,
    );
  }

  void setSelectedArea(String? area) {
    state = state.copyWith(
      selectedArea: area,
      selectedBlock: null,
      searchResult: null,
      kmlUrl: null,
      clearSearchResult: true,
    );
  }

  void setSelectedBlock(String? block) {
    state = state.copyWith(selectedBlock: block);
  }

  void setSearchResult(LandPlotInfo? info) {
    state = state.copyWith(searchResult: info, clearSearchResult: info == null);
  }

  void setLoading(bool value) {
    state = state.copyWith(isLoading: value);
  }

  // ================= AREAS =================
  Future<void> fetchAreas(String languageCode) async {
    state = state.copyWith(
      isLoadingAreas: true,
      areas: [],
      blocks: {},
      searchResult: null,
      kmlUrl: null,
    );

    try {
      final response = await Apis.getAreasList();
      if (response == null) return;

      final doc = xml.XmlDocument.parse(response);
      final jsonString = doc.findAllElements('string').single.text;

      final List decoded = jsonDecode(jsonString);

      final areas = decoded.map<Map<String, dynamic>>((e) {
        return {
          "code": e["code"]?.toString() ?? "",
          "name": languageCode == "ar" ? e["name_ar"] ?? "" : e["name"] ?? "",
        };
      }).toList();

      state = state.copyWith(areas: areas);
    } finally {
      state = state.copyWith(isLoadingAreas: false);
    }
  }

  // ================= BLOCKS =================
  Future<void> fetchBlocks(String areaCode) async {
    debugPrint("areaCode: $areaCode");
    state = state.copyWith(isLoadingBlocks: true);

    try {
      final response = await Apis.getBlocksList(areaCode);
      if (response == null) return;

      final doc = xml.XmlDocument.parse(response);
      final jsonString = doc.rootElement.text;

      final List decoded = jsonDecode(jsonString);

      final blocks = decoded.map<String>((e) {
        return e["text"].toString();
      }).toList();

      final updated = Map<String, List<String>>.from(state.blocks);
      updated[areaCode] = blocks;

      state = state.copyWith(blocks: updated);
    } finally {
      state = state.copyWith(isLoadingBlocks: false);
    }
  }

  // ================= SEARCH =================
  // ================= WHERE AM I =================
  Future<Map<String, dynamic>?> detectWhereAmI({
    required double latitude,
    required double longitude,
    required String lang,
  }) async {
    state = state.copyWith(isDetectingLocation: true);

    try {
      final res = await Apis.getWhereAmI(
        latitude: latitude,
        longitude: longitude,
        language: lang,
      );

      if (res == null) return null;

      final doc = xml.XmlDocument.parse(res);
      final jsonStr = doc.findAllElements('string').first.text;

      final outer = jsonDecode(jsonStr);
      final inner = jsonDecode(outer['data']);

      final kmlList = jsonDecode(inner['KmlFile']);
      final kmlUrl = kmlList.first['KMLPath'];

      state = state.copyWith(
        isDetectingLocation: false,
        whereAmIKmlUrl: kmlUrl,
      );

      // ✅ ALWAYS RETURN MAP
      return {"kmlUrl": kmlUrl, "lat": latitude, "lng": longitude};
    } catch (e) {
      debugPrint("❌ PARSE ERROR: $e");
      state = state.copyWith(isDetectingLocation: false);
      return null;
    }
  }

  Future<void> searchPlot({
    required String lang,
    required String area,
    required String block,
    required String plotNo,
  }) async {
    state = state.copyWith(isLoading: true, clearSearchResult: true);

    try {
      final res = await Apis.getMyAddressSearchService(
        lang,
        area,
        block,
        plotNo,
      );

      if (res == null) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final List decoded = jsonDecode(res);

      if (decoded.isEmpty) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final item = decoded.first;

      final kmlUrl = item["KMLPath"];

      if (kmlUrl == null || kmlUrl.isEmpty) {
        state = state.copyWith(isLoading: false);
        return;
      }

      // ✅ LOAD KML
      final kmlResponse = await http.get(Uri.parse(kmlUrl));

      if (kmlResponse.statusCode != 200) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final xmlDoc = xml.XmlDocument.parse(kmlResponse.body);
      final placemark = xmlDoc.findAllElements('Placemark').firstOrNull;

      if (placemark == null) {
        state = state.copyWith(isLoading: false);
        return;
      }

      final rawDescription =
          placemark.getElement('description')?.innerText ?? '';

      final landInfo = _parseKmlDescription(rawDescription);

      state = state.copyWith(
        isLoading: false,
        searchResult: landInfo,
        kmlUrl: kmlUrl,
      );
    } catch (e) {
      debugPrint("❌ ERROR: $e");
      state = state.copyWith(isLoading: false);
    }
  }
}

LandPlotInfo _parseKmlDescription(String html) {
  final text = html
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  String getValue(String label) {
    final regex = RegExp(
      '$label\\s*([^:]+?)(?=Plot Type|Plot ID|Plot Code|Plot Area|Block Code|Coordinates|\$)',
      caseSensitive: false,
    );
    return regex.firstMatch(text)?.group(1)?.trim() ?? '';
  }

  final coordMatch = RegExp(r'Coordinates\s*([0-9.\-]+)\s*,\s*([0-9.\-]+)')
      .firstMatch(text);

  final lat = double.tryParse(coordMatch?.group(1) ?? '') ?? 0.0;
  final lng = double.tryParse(coordMatch?.group(2) ?? '') ?? 0.0;

  return LandPlotInfo(
    areaName: getValue('^'),
    plotType: getValue('Plot Type'),
    plotId: getValue('Plot ID'),
    plotCode: getValue('Plot Code'),
    plotArea: getValue('Plot Area'),
    blockCode: getValue('Block Code'),
    coordinates: Coordinates(latitude: lat, longitude: lng),
  );
}
