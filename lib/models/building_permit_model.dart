class BuildingPermitModel {
  final String? referenceNumber;
  final String? licenseNumber;
  final String? serviceName;
  final String? block;
  final String? plot;
  final String? landType;
  final String? location;
  final String? date;
  final String? customerId;
  final String? customerType;
  final String? consultantsUrl;

  const BuildingPermitModel({
    this.referenceNumber,
    this.licenseNumber,
    this.serviceName,
    this.block,
    this.plot,
    this.landType,
    this.location,
    this.date,
    this.customerId,
    this.customerType,
    this.consultantsUrl,
  });

  factory BuildingPermitModel.fromJson(Map<String, dynamic> json) {
    return BuildingPermitModel(
      referenceNumber: json['ReferenceNumber']?.toString(),
      licenseNumber: json['LicenseNumber']?.toString(),
      serviceName: json['ServiceName'] as String?,
      block: json['Block'] as String?,
      plot: json['Plot']?.toString(),
      landType: json['LandType'] as String?,
      location: json['Location'] as String?,
      date: json['Date'] as String?,
      customerId: json['CustomerId']?.toString(),
      customerType: json['CustomerType']?.toString(),
      consultantsUrl: json['ConsultansUrl'] as String?,
    );
  }

  // Format: 2018-9-2 → 02 Sep 2018
  String get formattedDate {
    if (date == null) return '--';
    try {
      final parts = date!.split('-');
      if (parts.length != 3) return date!;
      final d = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${d.day.toString().padLeft(2, '0')} ${months[d.month - 1]} ${d.year}';
    } catch (_) {
      return date!;
    }
  }

  // LicenseNumber comes as "27910.0" — clean to "27910"
  String get cleanLicenseNumber {
    if (licenseNumber == null) return '--';
    final d = double.tryParse(licenseNumber!);
    return d != null ? d.toInt().toString() : licenseNumber!;
  }
}
