class LookupCountry {
  final int id;
  final String nameEn;
  final String nameAr;

  const LookupCountry({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory LookupCountry.fromJson(Map<String, dynamic> json) {
    return LookupCountry(
      id: json['id'] is int ? json['id'] : 0,
      nameEn: (json['NameEn'] ?? '').toString().trim(),
      nameAr: (json['NameAr'] ?? '').toString().replaceAll('\t', '').trim(),
    );
  }

  String name(bool isArabic) => isArabic && nameAr.isNotEmpty ? nameAr : nameEn;
}

class LookupEmirate {
  final int id;
  final String nameEn;
  final String nameAr;

  const LookupEmirate({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory LookupEmirate.fromJson(Map<String, dynamic> json) {
    return LookupEmirate(
      id: json['id'] is int ? json['id'] : 0, // was 'EmirateStateId' ✗ → 'id' ✓
      nameEn: (json['NameEn'] ?? '').toString().trim(),
      nameAr: (json['NameAr'] ?? '').toString().trim(),
    );
  }

  String name(bool isArabic) => isArabic && nameAr.isNotEmpty ? nameAr : nameEn;
}

class LookupCity {
  final int id;
  final String nameEn;
  final String nameAr;

  const LookupCity({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory LookupCity.fromJson(Map<String, dynamic> json) {
    return LookupCity(
      id: json['id'] is int ? json['id'] : 0, // was 'EmirateCityId' ✗ → 'id' ✓
      nameEn: (json['NameEn'] ?? '').toString().trim(),
      nameAr: (json['NameAr'] ?? '').toString().trim(),
    );
  }

  String name(bool isArabic) => isArabic && nameAr.isNotEmpty ? nameAr : nameEn;
}

class LookupLocation {
  final int id;
  final String nameEn;
  final String nameAr;

  const LookupLocation({
    required this.id,
    required this.nameEn,
    required this.nameAr,
  });

  factory LookupLocation.fromJson(Map<String, dynamic> json) {
    return LookupLocation(
      id: json['Id'] is int
          ? json['Id']
          : 0, // was 'LocationId' ✗ → 'Id' ✓ (capital I)
      nameEn: (json['LocationEn'] ?? '')
          .toString()
          .trim(), // was 'LocationNameEn' ✗ → 'LocationEn' ✓
      nameAr: (json['LocationAr'] ?? '')
          .toString()
          .trim(), // was 'LocationNameAr' ✗ → 'LocationAr' ✓
    );
  }

  String name(bool isArabic) => isArabic && nameAr.isNotEmpty ? nameAr : nameEn;
}
