class BLicenseList {
  final String? licenseNo; // LicenseNo
  final String? businessNameAr; // BusinessName_Ar
  final String? businessNameEn; // BusinessName_En
  final String? ownerShipAr; // OwnerShipAr
  final String? ownerShipEn; // OwnerShipEn
  final String? ownerSharePercentage; // OwnerSharePercentage
  final String? expiryDate; // ExpiryDate
  final String? filePath; // FilePath

  const BLicenseList({
    this.licenseNo,
    this.businessNameAr,
    this.businessNameEn,
    this.ownerShipAr,
    this.ownerShipEn,
    this.ownerSharePercentage,
    this.expiryDate,
    this.filePath,
  });

  factory BLicenseList.fromJson(Map<String, dynamic> j) => BLicenseList(
    licenseNo: j['LicenseNo'] as String?,
    businessNameAr: j['BusinessName_Ar'] as String?,
    businessNameEn: j['BusinessName_En'] as String?,
    ownerShipAr: j['OwnerShipAr'] as String?,
    ownerShipEn: j['OwnerShipEn'] as String?,
    ownerSharePercentage: j['OwnerSharePercentage'] as String?,
    expiryDate: j['ExpiryDate'] as String?,
    filePath: j['FilePath'] as String?,
  );

  bool get isExpired {
    if (expiryDate == null) return false;
    try {
      final parts = expiryDate!.split('/');
      if (parts.length < 3) return false;
      final d = DateTime(
        int.parse(parts[2]),
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      return d.isBefore(DateTime.now());
    } catch (_) {
      return false;
    }
  }
}

class BOwnershipList {
  final String? buildingNo;
  final String? eServiceNo;
  final String? buildingName;
  final String? locationName;
  final String? blockNo;
  final String? plotNo;
  final String? manageRole;

  const BOwnershipList({
    this.buildingNo,
    this.eServiceNo,
    this.buildingName,
    this.locationName,
    this.blockNo,
    this.plotNo,
    this.manageRole,
  });

  factory BOwnershipList.fromJson(Map<String, dynamic> j) => BOwnershipList(
    buildingNo: j['BuildingNo'] as String?,
    eServiceNo: j['EServiceNo'] as String?,
    buildingName: j['BuildingName'] as String?,
    locationName: j['LocationName'] as String?,
    blockNo: j['BlockNo'] as String?,
    plotNo: j['PLotNO'] as String?,
    manageRole: j['ManageRole'] as String?,
  );

  String locationEn() => locationName?.split('||').first.trim() ?? '—';
  String locationAr() {
    final parts = locationName?.split('||');
    return (parts != null && parts.length > 1)
        ? parts.last.trim()
        : (locationName ?? '—');
  }
}
