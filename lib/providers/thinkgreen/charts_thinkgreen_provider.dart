import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:xml/xml.dart';

class ChartDataState {
  final bool loading;

  final List<String> wasteLabels;
  final List<double> wasteValues;

  final List<String> monthLabels;
  final List<double> monthValues;

  final List<String> campaignLabels;
  final List<double> campaignValues;

  const ChartDataState({
    this.loading = true,
    this.wasteLabels = const [],
    this.wasteValues = const [],
    this.monthLabels = const [],
    this.monthValues = const [],
    this.campaignLabels = const [],
    this.campaignValues = const [],
  });

  ChartDataState copyWith({
    bool? loading,
    List<String>? wasteLabels,
    List<double>? wasteValues,
    List<String>? monthLabels,
    List<double>? monthValues,
    List<String>? campaignLabels,
    List<double>? campaignValues,
  }) {
    return ChartDataState(
      loading: loading ?? this.loading,
      wasteLabels: wasteLabels ?? this.wasteLabels,
      wasteValues: wasteValues ?? this.wasteValues,
      monthLabels: monthLabels ?? this.monthLabels,
      monthValues: monthValues ?? this.monthValues,
      campaignLabels: campaignLabels ?? this.campaignLabels,
      campaignValues: campaignValues ?? this.campaignValues,
    );
  }
}

class ChartNotifier extends StateNotifier<ChartDataState> {
  final Ref ref;

  ChartNotifier(this.ref) : super(const ChartDataState()) {
    load();
  }

  String s(XmlElement e, String tag) =>
      e.findAllElements(tag).firstOrNull?.innerText ?? '';

  double d(String v) => double.tryParse(v) ?? 0;

  Future<void> load() async {
    try {
      final result = await Apis.getCountsMain(role: '2');

      if (result == null || result['IsSucsess'] != true) return;

      dynamic data = result['data'] ?? result;

      // 🔥 Ensure JSON is decoded (if still string)
      if (data is String) {
        data = jsonDecode(data);
      }

      if (data is! Map<String, dynamic>) {
        throw Exception("Invalid API response format");
      }

      // ================= ROOT =================
      final typeList = (data['TypeList'] ?? {}) as Map<String, dynamic>;

      // ================= WASTE (Contributors) =================
      final wasteData =
          (typeList['ContributorsDetailsTypeWaste'] ?? []) as List;

      final wasteLabels = wasteData.map<String>((e) {
        if (e is! Map) return '';
        return ref.read(languageProvider).isRTL
            ? e['WasteTypeNameAr'].toString()
            : e['WasteTypeNameEN'].toString();
      }).toList();

      final wasteValues = wasteData.map<double>((e) {
        if (e is! Map) return 0;

        return double.tryParse(e['Quantity']?.toString() ?? '0') ?? 0;
      }).toList();

      // ================= MONTH =================
      final monthRaw = typeList['ContributorsDetailsTypeMonthWise'];

      List monthList = [];

      if (monthRaw is Map<String, dynamic>) {
        monthList = monthRaw['MonthWiseList'] ?? [];
      } else if (monthRaw is List) {
        monthList = monthRaw;
      }

      final monthLabels = monthList.map<String>((e) {
        if (e is! Map) return '';

        final name = (e['MonthName'] ?? '').toString();
        return name.length >= 3 ? name.substring(0, 3) : name;
      }).toList();

      final monthValues = monthList.map<double>((e) {
        if (e is! Map) return 0;

        return double.tryParse(e['Quantity']?.toString() ?? '0') ?? 0;
      }).toList();

      // ================= CAMPAIGN =================
      final campaignRaw = typeList['ContributorsDetailsTypeCampaign'];

      List campaignList = [];

      if (campaignRaw is Map<String, dynamic>) {
        campaignList = campaignRaw['CampaignList'] ?? [];
      } else if (campaignRaw is List) {
        campaignList = campaignRaw;
      }

      final campaignLabels = campaignList.map<String>((e) {
        if (e is! Map) return '';

        final name = ref.read(languageProvider).isRTL
            ? (e['CampaignNameAr'] ?? '')
            : (e['CampaignNameEN'] ?? '');

        final safe = name.toString();
        return safe.length > 9 ? safe.substring(0, 9) : safe;
      }).toList();

      final campaignValues = campaignList.map<double>((e) {
        if (e is! Map) return 0;

        return double.tryParse(e['CampaignQuantity']?.toString() ?? '0') ?? 0;
      }).toList();

      // ================= STATE UPDATE =================
      state = state.copyWith(
        loading: false,
        wasteLabels: wasteLabels,
        wasteValues: wasteValues,
        monthLabels: monthLabels,
        monthValues: monthValues,
        campaignLabels: campaignLabels,
        campaignValues: campaignValues,
      );

      debugPrint("✅ RIVERPOD CHART LOADED SUCCESSFULLY");
    } catch (e, stack) {
      debugPrint("❌ ERROR: $e");
      debugPrint("❌ STACK: $stack");

      state = state.copyWith(loading: false);
    }
  }
}

final chartProvider = StateNotifierProvider<ChartNotifier, ChartDataState>(
  (ref) => ChartNotifier(ref),
);
