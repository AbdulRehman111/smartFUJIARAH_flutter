import 'package:flutter/material.dart';

const WASTETYPE_USEDCOOKING_OIL = "4";
const WASTETYPE_USEDFURBITURE = "5";
const FOODDONATION_REQTYPE = '10007';
const USEDFURNITUREREQTYPE = '10008';
const manjamiReqType = '1';
const ShreddingReqType = '10009';
const REPORT_INCIDENT_REQTYPE = '2';
const USED_COOKINGOIL_REQTYPE = '3';

class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://dev.fujmun.gov.ae/',
  );

  static const bool isDeveloperMode = bool.fromEnvironment(
    'IS_DEVELOPER_MODE',
    defaultValue: true,
  );
  static const String appPackageName = String.fromEnvironment(
    'APP_PACKAGE_NAME',
    defaultValue: 'gov.ae.fujmun.smartfujairah',
  );
  // ─── DEVELOPER MODE ─────────────────────────────────────────
  // Release builds use production by default. Set one of these dart-defines to
  // true only for an explicitly approved staging build.

  static const bool isDeveloperModeWallet = bool.fromEnvironment(
    'IS_DEVELOPER_MODE_WALLET',
    defaultValue: true,
  );
  static const String mapboxAccessToken = String.fromEnvironment(
    'MAPBOX_ACCESS_TOKEN',
    defaultValue: '',
  );

  //UAE Pass Configuration
  static const String uaePassClientId = String.fromEnvironment(
    'UAE_PASS_CLIENT_ID',
    defaultValue: 'fuj_mun_mobile_prod',
  );

  static const String uaePassRedirectUri = String.fromEnvironment(
    'UAE_PASS_REDIRECT_URI',
    defaultValue: 'smartfujairah://uaepass/',
  );

  static const String uaePassScope = String.fromEnvironment(
    'UAE_PASS_SCOPE',
    defaultValue: 'urn:uae:digitalid:profile:general',
  );
  static const String uaePassClientSecret = String.fromEnvironment(
    'UAE_PASS_CLIENT_SECRET',
    defaultValue: 'P6w1qc3munk1c3fujbq',
  );
  static const String uaePassAuthorizeUrl = String.fromEnvironment(
    'UAE_PASS_AUTHORIZE_URL',
    defaultValue: 'https://id.uaepass.ae/idshub/authorize',
  );
  static const String uaePassAcrValue = String.fromEnvironment(
    'UAE_PASS_ACR_VALUE',
    defaultValue: 'urn:digitalid:authentication:flow:mobileondevice',
  );
  static const String uaePassState = String.fromEnvironment(
    'UAE_PASS_STATE',
    defaultValue: 'ShNP22hyl1jUU2RGjTRkpg==',
  );
  static const String uaePassBaseUrl = String.fromEnvironment(
    'UAE_PASS_BASE_URL',
    defaultValue: 'https://id.uaepass.ae/idshub/',
  );

  // ─────────────────────────────────────────────────────────────

  // Still insecure: these are compiled into the app.
  static const String walletUsername = String.fromEnvironment(
    'WALLET_USERNAME',
  );

  static const String walletPassword = String.fromEnvironment(
    'WALLET_PASSWORD',
  );
  static const String walletNewUsername = String.fromEnvironment(
    'WALLET_NEW_USERNAME',
  );
  static const String walletNewPassword = String.fromEnvironment(
    'WALLET_NEW_PASSWORD',
  );
  static const String vendorUsername = String.fromEnvironment(
    'VENDOR_USERNAME',
  );
  static const String vendorPassword = String.fromEnvironment(
    'VENDOR_PASSWORD',
  );
  static const String encryptUsername = String.fromEnvironment(
    'ENCRYPT_USERNAME',
  );
  static const String encryptPassword = String.fromEnvironment(
    'ENCRYPT_PASSWORD',
  );
  static const String usernameAuth = String.fromEnvironment('USERNAME_AUTH');
  static const String passwordAuth = String.fromEnvironment('PASSWORD_AUTH');

  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'smartFUJAIRAH',
  );
  static const String appVersion = String.fromEnvironment(
    'APP_VERSION',
    defaultValue: '10.0.1',
  );
  static const String appBuildNumber = String.fromEnvironment(
    'APP_BUILD_NUMBER',
    defaultValue: '1',
  );
  static const String appBuildDate = String.fromEnvironment(
    'APP_BUILD_DATE',
    defaultValue: '2024-06-10',
  );
  static const String mapboxUrlDarkMap = String.fromEnvironment(
    'MAPBOX_URL_DARK_MAP',
    defaultValue: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/256/{z}/{x}/{y}@2x?access_token=',
  );
  static const String mapboxUrlLightMap = String.fromEnvironment(
    'MAPBOX_URL_LIGHT_MAP',
    defaultValue: 'https://api.mapbox.com/styles/v1/mapbox/light-v10/tiles/256/{z}/{x}/{y}@2x?access_token=',
  );
  static const String mapboxUrlSatelliteMap = String.fromEnvironment(
    'MAPBOX_URL_SATELLITE_MAP',
    defaultValue: 'https://api.mapbox.com/styles/v1/mapbox/satellite-v9/tiles/256/{z}/{x}/{y}@2x?access_token=',
  );
  static const String mapboxUrlSatelliteStreetsMap = String.fromEnvironment(
    'MAPBOX_URL_SATELLITE_STREETS_MAP',
    defaultValue: 'https://api.mapbox.com/styles/v1/mapbox/satellite-streets-v12/tiles/256/{z}/{x}/{y}@2x?access_token=',
  );
  static const String mapboxUrlStreetsMap = String.fromEnvironment(
    'MAPBOX_URL_STREETS_MAP',
    defaultValue: 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/256/{z}/{x}/{y}@2x?access_token=',
  );
  static const String sandboxApiKey = String.fromEnvironment('SANDBOX_API_KEY');
  static const String sandboxOutletId = String.fromEnvironment(
    'SANDBOX_OUTLET_ID',
  );
  static const String appleMerchantId = String.fromEnvironment(
    'APPLE_MERCHANT_ID',
  );
  static const String googleMerchantId = String.fromEnvironment(
    'GOOGLE_MERCHANT_ID',
  );
  static const String mapboxSatellite = String.fromEnvironment(
    'MAPBOX_SATELLITE',
  );
  static const String encKey = String.fromEnvironment('ENC_KEY');
  static const String googleMap = String.fromEnvironment('GOOGLE_MAP');
  static const String mapboxUrlMap = String.fromEnvironment('MAPBOX_URL_MAP');

  static const String leafletMap = String.fromEnvironment('LEAFLET_MAP');

  static const String leafletSatellite = String.fromEnvironment(
    'LEAFLET_SATELLITE',
  );

  static const String leafletStreetMap = String.fromEnvironment(
    'LEAFLET_STREET_MAP',
  );
  static const String googleSatellite = String.fromEnvironment(
    'GOOGLE_SATELLITE',
  );
  static const String googleMapPrefix = String.fromEnvironment(
    'GOOGLE_MAP_PREFIX',
  );
}

final String walletNewUsername = AppConfig.walletNewUsername.isNotEmpty
    ? AppConfig.walletNewUsername
    : "";
final String walletNewPassword = AppConfig.walletNewPassword.isNotEmpty
    ? AppConfig.walletNewPassword
    : "";

final String vendorUsername = AppConfig.vendorUsername.isNotEmpty
    ? AppConfig.vendorUsername
    : "";
final String vendorPassword = AppConfig.vendorPassword.isNotEmpty
    ? AppConfig.vendorPassword
    : "";

final String encryptusername = AppConfig.encryptUsername.isNotEmpty
    ? AppConfig.encryptUsername
    : "";
final String encryptpassword = AppConfig.encryptPassword.isNotEmpty
    ? AppConfig.encryptPassword
    : "";

final String usernameAuth = AppConfig.usernameAuth.isNotEmpty
    ? AppConfig.usernameAuth
    : "";
final String passwordAuth = AppConfig.passwordAuth.isNotEmpty
    ? AppConfig.passwordAuth
    : "";

const subscriptionName = "smartFujairah";

//region Common Configs
enum UserType { individual, company, guest }

//region Mail And Tel URL
const MAIL_TO = 'mailto:';
const TEL = 'tel:';

final locale = WidgetsBinding.instance.platformDispatcher.locale;

const downloadHandlerForWalletBasePath =
    "https://api.fujmun.gov.ae/cleaningapi/api/filehandler/GetFiles?filePath=";

String getCurrentUserId() => "user_12345";

class UserNotifier extends ChangeNotifier {
  String userId = getCurrentUserId();
}

const Set<String> otpBypassUsers = {
  'fmmobile',
  'fmcmmobile',
  'fmtest',
  'fmctest',
};
