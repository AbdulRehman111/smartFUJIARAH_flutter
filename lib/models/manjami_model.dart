import 'package:flutter/material.dart';
import 'package:smartfujairah/network/apis_services.dart';

class TypeListModel {
  final String? totalContributions;
  final List<ContributorType> contributorsDetailsType;

  TypeListModel({
    this.totalContributions,
    required this.contributorsDetailsType,
  });

  static Future<TypeListModel> fromJsonAsync(Map<String, dynamic> json) async {
    final listRaw = json['ContributorsDetailsType'] ?? [];
    final list = XmlSafeParser.list(listRaw);

    final parsed = <ContributorType>[];

    for (var e in list) {
      if (e is Map<String, dynamic>) {
        parsed.add(ContributorType.fromJson(e));
      }
    }

    return TypeListModel(
      totalContributions: json['TotalContributions']?.toString(),
      contributorsDetailsType: parsed,
    );
  }
}

class ContributorType {
  final String? totalRequests;
  final String? totalContribution;

  ContributorType({this.totalRequests, this.totalContribution});

  factory ContributorType.fromJson(Map<String, dynamic> json) {
    return ContributorType(
      totalRequests: json['TotalRequests']?.toString(),
      totalContribution: json['TotalContribution']?.toString(),
    );
  }
}

class ManjamiBinResponse {
  final bool? isSuccess;
  final String? loginRole;
  final List<EmpBinDetails>? empBinDetails;
  final List<BuildingDetails>? buildingDetails;
  final Map<String, dynamic>? raw;
  final String? inspectorID;

  ManjamiBinResponse({
    this.isSuccess,
    this.loginRole,
    this.empBinDetails,
    this.buildingDetails,
    this.raw,
    this.inspectorID,
  });

  /// ✅ Async parsing
  static Future<ManjamiBinResponse> fromJsonAsync(
    Map<String, dynamic> json,
  ) async {
    final empRaw = json['EmpBinDetails']?['TypeList'];
    final empListRaw = XmlSafeParser.list(empRaw);

    final empList = <EmpBinDetails>[];
    for (var e in empListRaw) {
      if (e is Map<String, dynamic>) {
        empList.add(await EmpBinDetails.fromJsonAsync(e));
      }
    }

    final buildingRaw = json['BuildingDetails'];
    final buildingListRaw = XmlSafeParser.list(buildingRaw);

    final buildingList = <BuildingDetails>[];
    for (var e in buildingListRaw) {
      if (e is Map<String, dynamic>) {
        buildingList.add(await BuildingDetails.fromJsonAsync(e));
      }
    }

    return ManjamiBinResponse(
      isSuccess: XmlSafeParser.boolVal(json['IsSucsess']),
      loginRole: XmlSafeParser.string(json['LoginRole']),
      empBinDetails: empList,
      buildingDetails: buildingList,
      raw: json,
      inspectorID: XmlSafeParser.string(json['InspectorID']),
    );
  }
}

class BuildingDetails {
  final String? id;
  final String? nameEn;
  final String? nameAr;
  final String? binId;
  final String? binTagId;
  final String? buildingNameEn;
  final double? totalCollection;
  final List<dynamic>? subscriptions;
  final String? encryptedFinanceNo;
  final String? lastReqDate;
  final String? lastReqCollection;
  final String? lastReqRefNo;
  final String? totalRequest;

  BuildingDetails({
    this.id,
    this.nameEn,
    this.nameAr,
    this.binId,
    this.binTagId,
    this.buildingNameEn,
    this.totalCollection,
    this.encryptedFinanceNo,
    this.subscriptions,
    this.lastReqDate,
    this.lastReqCollection,
    this.lastReqRefNo,
    this.totalRequest,
  });

  // ✅ Async factory for encryption
  static Future<BuildingDetails> fromJsonAsync(
    Map<String, dynamic> json,
  ) async {
    String? encryptedFinanceNo;
    if (json['Id'] != null) {
      encryptedFinanceNo = await Apis.encryptCustomerId(json['Id'].toString());
    }

    double? parseDouble(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value);
      return null;
    }

    return BuildingDetails(
      id: json['Id']?.toString(),
      binId: json['binId']?.toString(),
      binTagId: json['BinTagID']?.toString(),
      buildingNameEn: json['BuildingNameEn']?.toString(),
      totalCollection: parseDouble(json['TotalCollection']),
      subscriptions: json['Subscriptions'] as List?,
      lastReqDate: json['LastReqDate']?.toString(),
      lastReqCollection: json['LastReqCollection']?.toString(),
      lastReqRefNo: json['LastReqRefNo']?.toString(),
      totalRequest: json['TotalRequest']?.toString(),
      nameEn: json['BuildingNameEn']?.toString(),
      nameAr: json['BuildingNameAr']?.toString(),
      encryptedFinanceNo: encryptedFinanceNo,
    );
  }
}

class EmpBinDetails {
  final String? binId;
  final String? binTagId;
  final String? nameEn;
  final double? totalCollection;
  final double? totalHoursConsumed;

  final String? finance;
  final String? encryptedFinanceNo;
  final String? collAddress;
  final String? department;
  final String? locX;
  final String? locY;
  final String? email;
  final String? section;
  final List<dynamic>? subscriptions;
  final String? lastReqDate;
  final String? lastReqCollection;
  final String? lastReqRefNo;
  final String? totalRequest;

  EmpBinDetails({
    this.binId,
    this.binTagId,
    this.nameEn,
    this.totalCollection,
    this.totalHoursConsumed,
    this.finance,
    this.encryptedFinanceNo,
    this.collAddress,
    this.department,
    this.locX,
    this.locY,
    this.email,
    this.section,
    this.subscriptions,
    this.lastReqDate,
    this.lastReqCollection,
    this.lastReqRefNo,
    this.totalRequest,
  });

  // ✅ use static async method instead
  static Future<EmpBinDetails> fromJsonAsync(Map<String, dynamic> json) async {
    String? encryptedFinanceNo;
    if (json['finance'] != null) {
      encryptedFinanceNo = await Apis.encryptCustomerId(
        json['finance'].toString(),
      );
    }

    double? parseDouble(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value);
      return null;
    }

    return EmpBinDetails(
      binId: json['binId']?.toString(),
      binTagId: json['BinTagID']?.toString(),
      nameEn: json['NameEn']?.toString(),
      totalCollection: parseDouble(json['TotalCollection']),
      totalHoursConsumed: parseDouble(json['TotalHoursConsumed']),
      finance: json['finance']?.toString(),
      collAddress: json['collAddress']?.toString(),
      department: json['department']?.toString(),
      locX: json['locX']?.toString(),
      locY: json['locY']?.toString(),
      email: json['email']?.toString(),
      section: json['section']?.toString(),
      subscriptions: json['Subscripions'] as List?,
      lastReqDate: json['LastReqDate']?.toString(),
      lastReqCollection: json['LastReqCollection']?.toString(),
      lastReqRefNo: json['LastReqRefNo']?.toString(),
      totalRequest: json['TotalRequest']?.toString(),
      encryptedFinanceNo: encryptedFinanceNo,
    );
  }
}

class EmployeeStats {
  final double totalCollection;
  final double lastReqCollection;
  final int totalRequest;
  final String? lastReqDate;
  final double totalHoursConsumed;

  EmployeeStats({
    required this.totalCollection,
    required this.lastReqCollection,
    required this.totalRequest,
    required this.lastReqDate,
    required this.totalHoursConsumed,
  });

  @override
  String toString() {
    return 'EmployeeStats(totalCollection: $totalCollection, '
        'lastReqCollection: $lastReqCollection, '
        'totalRequest: $totalRequest, '
        'lastReqDate: $lastReqDate, '
        'totalHoursConsumed: $totalHoursConsumed)';
  }
}

Map<String, dynamic> calculateEmployeeStats(EmployeeStats stats) {
  debugPrint("📌 Stats: $stats");

  // 1 KG = 5 minutes
  double calInMinutes = stats.totalCollection * 5;
  double calInHours = calInMinutes / 60;

  double totalNoOfHours = calInHours - stats.totalHoursConsumed;

  // Remaining days & hours
  double calInDays = double.parse((totalNoOfHours / 9).toStringAsFixed(1));
  int remainingDays = calInDays.floor();
  double remainingHours = double.parse(
    ((calInDays - remainingDays) * 9).toStringAsFixed(1),
  );

  // Consumed days & hours
  double totalConsumedDays = double.parse(
    (stats.totalHoursConsumed / 9).toStringAsFixed(1),
  );
  int consumedDays = totalConsumedDays.floor();
  double consumedHours = double.parse(
    ((totalConsumedDays - consumedDays) * 9).toStringAsFixed(1),
  );

  debugPrint("📌 Remaining: $remainingDays days & $remainingHours hours");
  debugPrint("📌 Consumed: $consumedDays days & $consumedHours hours");

  return {
    "remainingDays": remainingDays,
    "remainingHours": remainingHours,
    "consumedDays": consumedDays,
    "consumedHours": consumedHours,
  };
}

class XmlSafeParser {
  static dynamic unwrap(dynamic v) {
    if (v is Map && v.containsKey(r'$t')) {
      return unwrap(v[r'$t']);
    }
    return v;
  }

  static String? string(dynamic v) {
    final value = unwrap(v);
    if (value == null) return null;
    return value.toString();
  }

  static bool? boolVal(dynamic v) {
    final value = unwrap(v);
    if (value == null) return null;

    if (value is bool) return value;

    if (value is String) {
      return value.toLowerCase() == 'true';
    }

    return null;
  }

  static double? doubleVal(dynamic v) {
    final value = unwrap(v);
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static List list(dynamic v) {
    final value = unwrap(v);
    if (value == null) return [];
    if (value is List) return value;
    return [value];
  }
}
