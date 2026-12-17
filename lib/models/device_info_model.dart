// ── Device info model ────────────────────────────────────────────────
class DeviceInfoData {
  final String platform;
  final String osVersion;
  final String deviceModel;
  final String deviceBrand;
  final String deviceId;
  final String appVersion;
  final String buildNumber;
  final String appPackage;
  final String screenResolution;
  final String locale;
  final bool isPhysicalDevice;

  const DeviceInfoData({
    required this.platform,
    required this.osVersion,
    required this.deviceModel,
    required this.deviceBrand,
    required this.deviceId,
    required this.appVersion,
    required this.buildNumber,
    required this.appPackage,
    required this.screenResolution,
    required this.locale,
    required this.isPhysicalDevice,
  });

  DeviceInfoData copyWith({String? screenResolution, String? locale}) {
    return DeviceInfoData(
      platform: platform,
      osVersion: osVersion,
      deviceModel: deviceModel,
      deviceBrand: deviceBrand,
      deviceId: deviceId,
      appVersion: appVersion,
      buildNumber: buildNumber,
      appPackage: appPackage,
      screenResolution: screenResolution ?? this.screenResolution,
      locale: locale ?? this.locale,
      isPhysicalDevice: isPhysicalDevice,
    );
  }

  Map<String, dynamic> toJson() => {
    'platform': platform,
    'os_version': osVersion,
    'device_model': deviceModel,
    'device_brand': deviceBrand,
    'device_id': deviceId,
    'app_version': appVersion,
    'build_number': buildNumber,
    'app_package': appPackage,
    'screen_resolution': screenResolution,
    'locale': locale,
    'is_physical_device': isPhysicalDevice,
  };
}
