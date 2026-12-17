import 'package:smartfujairah/core/translations/translations.dart';

// Model Classes
class ServiceDetail {
  final String id;
  final String description;
  final List<ProcedureStep> procedureSteps;
  final List<ServiceRule> serviceRules;
  final List<PaymentMode> paymentModes;

  ServiceDetail({
    required this.id,
    required this.description,
    required this.procedureSteps,
    required this.serviceRules,
    required this.paymentModes,
  });

  factory ServiceDetail.fromJson(Map<String, dynamic> json, String lang) {
    final isArabic = lang == 'ar';
    return ServiceDetail(
      id: json['Id'].toString(),
      description: isArabic
          ? (json['DescriptionAr'] ??
                Translations.get('service.noDescription', lang))
          : (json['DescriptionEn'] ??
                Translations.get('service.noDescription', lang)),
      procedureSteps: (json['ProcedureStep'] as List<dynamic>? ?? [])
          .map((e) => ProcedureStep.fromJson(e, lang))
          .toList(),
      serviceRules: (json['ServiceRules'] as List<dynamic>? ?? [])
          .map((e) => ServiceRule.fromJson(e, lang))
          .toList(),
      paymentModes: (json['PaymentMode'] as List<dynamic>? ?? [])
          .map((e) => PaymentMode.fromJson(e, lang))
          .toList(),
    );
  }
}

class ProcedureStep {
  final String title;
  final List<RequiredDoc> docs;

  ProcedureStep({required this.title, required this.docs});

  factory ProcedureStep.fromJson(Map<String, dynamic> json, String lang) {
    final isArabic = lang == 'ar';
    final docsList = (json['RequiredDocsforStep'] as List<dynamic>? ?? [])
        .map((e) => RequiredDoc.fromJson(e, lang))
        .toList();
    return ProcedureStep(
      title: isArabic
          ? (json['NameAr'] ?? Translations.get('service.unnamedStep', lang))
          : (json['NameEn'] ?? Translations.get('service.unnamedStep', lang)),
      docs: docsList,
    );
  }
}

class RequiredDoc {
  final String name;
  final List<String> locations;

  RequiredDoc({required this.name, required this.locations});

  factory RequiredDoc.fromJson(Map<String, dynamic> json, String lang) {
    final isArabic = lang == 'ar';
    final field = isArabic ? 'StepLocationAr' : 'StepLocationEn';
    final locs =
        json[field]?.toString().split('/').map((e) => e.trim()).toList() ?? [];
    return RequiredDoc(
      name: isArabic
          ? (json['DocNameAr'] ??
                Translations.get('service.notAvailable', lang))
          : (json['DocNameEn'] ??
                Translations.get('service.notAvailable', lang)),
      locations: locs,
    );
  }
}

class ServiceRule {
  final String rule;

  ServiceRule({required this.rule});

  factory ServiceRule.fromJson(Map<String, dynamic> json, String lang) {
    final isArabic = lang == 'ar';
    return ServiceRule(
      rule: isArabic ? (json['RuleAr'] ?? "") : (json['RuleEn'] ?? ""),
    );
  }
}

class PaymentMode {
  final String methodName;
  final String category;
  final String fee;

  PaymentMode({
    required this.methodName,
    required this.category,
    required this.fee,
  });

  factory PaymentMode.fromJson(Map<String, dynamic> json, String lang) {
    final isArabic = lang == 'ar';
    final currency = Translations.get('service.currency', lang);
    final fallback = Translations.get('service.notAvailable', lang);
    return PaymentMode(
      methodName: isArabic
          ? (json['MethodNameAr'] ?? fallback)
          : (json['MethodNameEn'] ?? fallback),
      category: isArabic
          ? (json['CategoryAR'] ?? fallback)
          : (json['CategoryEn'] ?? fallback),
      fee: json['Fee'] != null ? "${json['Fee']} $currency" : fallback,
    );
  }
}
