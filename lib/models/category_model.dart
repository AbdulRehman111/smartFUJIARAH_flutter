import 'package:flutter/material.dart';

class Category {
  final int id;
  final String heading1;
  final String heading2;
  final String heading3;
  final String icon;
  final int packageId;
  final String type;

  const Category({
    required this.id,
    required this.heading1,
    required this.heading2,
    required this.heading3,
    required this.icon,
    required this.packageId,
    required this.type,
  });
  String title(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;

    return lang == 'ar'
        ? (heading3.isNotEmpty ? heading3 : heading2)
        : (heading2.isNotEmpty ? heading2 : heading3);
  }

  factory Category.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const Category(
        id: 0,
        heading1: '',
        heading2: '',
        heading3: '',
        icon: '',
        packageId: 0,
        type: 'Individual',
      );
    }

    return Category(
      id: _parseInt(json['Id']),
      heading1: _parseString(json['Heading1']),
      heading2: _parseString(json['Heading2']),
      heading3: _parseString(json['Heading3']),
      icon: _parseString(json['IconURL']),
      packageId: _parseInt(json['PackageId']),
      type: _parseString(json['Type'], defaultValue: 'Individual'),
    );
  }

  /// Convert cached JSON list into Category list
  static List<Category> fromJsonList(dynamic json) {
    if (json == null || json is! List) {
      return [];
    }

    return json
        .whereType<Map>()
        .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'Id': id,
      'Heading1': heading1,
      'Heading2': heading2,
      'Heading3': heading3,
      'IconURL': icon,
      'PackageId': packageId,
      'Type': type,
    };
  }

  Category copyWith({
    int? id,
    String? heading1,
    String? heading2,
    String? heading3,
    String? icon,
    int? packageId,
    String? type,
  }) {
    return Category(
      id: id ?? this.id,
      heading1: heading1 ?? this.heading1,
      heading2: heading2 ?? this.heading2,
      heading3: heading3 ?? this.heading3,
      icon: icon ?? this.icon,
      packageId: packageId ?? this.packageId,
      type: type ?? this.type,
    );
  }
}

/// ===============================
/// COMPLAINT CATEGORY
/// ===============================
class ComplaintCategory {
  final String id;
  final String nameEn;
  final String nameAr;

  const ComplaintCategory({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory ComplaintCategory.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ComplaintCategory(id: '', nameEn: '', nameAr: '');
    }

    return ComplaintCategory(
      id: _parseString(json["id"]),
      nameEn: _parseString(json["nameEn"]),
      nameAr: _parseString(json["nameAr"]),
    );
  }

  String title(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    return langCode == 'ar' ? nameAr : nameEn;
  }
}

/// ===============================
/// BRANCHES MODEL
/// ===============================
class Branches {
  final String id;
  final String nameEn;
  final String nameAr;

  const Branches({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory Branches.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const Branches(id: '', nameEn: '', nameAr: '');
    }

    return Branches(
      id: _parseString(json["ID"]),
      nameEn: _parseString(json["NameEn"]),
      nameAr: _parseString(json["NameAr"]),
    );
  }

  String title(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return lang == 'ar' ? nameAr : nameEn;
  }

  Map<String, dynamic> toJson() => {
    "ID": id,
    "NameEn": nameEn,
    "NameAr": nameAr,
  };
}

/// ===============================
/// MAIN COMPLAINT CATEGORY
/// ===============================
class ComplaintMainCategory {
  final String id;
  final String nameEn;
  final String nameAr;

  const ComplaintMainCategory({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory ComplaintMainCategory.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const ComplaintMainCategory(id: '', nameEn: '', nameAr: '');
    }

    return ComplaintMainCategory(
      id: _parseString(json["MainCategoryID"]),
      nameEn: _parseString(json["MainCategoryEn"]),
      nameAr: _parseString(json["MainCategory"]),
    );
  }

  String title(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    return langCode == 'ar' ? nameAr : nameEn;
  }
}

/// ===============================
/// SUB CATEGORY
/// ===============================
class SubCategory {
  final String id;
  final String nameEn;
  final String nameAr;

  const SubCategory({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory SubCategory.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const SubCategory(id: '', nameEn: '', nameAr: '');
    }

    return SubCategory(
      id: _parseString(json["SubCategoryID"]),
      nameEn: _parseString(json["SubCategoryEn"]),
      nameAr: _parseString(json["SubCategory"]),
    );
  }

  String title(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    return langCode == 'ar' ? nameAr : nameEn;
  }
}

/// ===============================
/// SAFE PARSING HELPERS
/// ===============================

String _parseString(dynamic value, {String defaultValue = ''}) {
  if (value == null) return defaultValue;
  return value.toString().trim();
}

int _parseInt(dynamic value, {int defaultValue = 0}) {
  if (value == null) return defaultValue;
  if (value is int) return value;
  return int.tryParse(value.toString()) ?? defaultValue;
}
