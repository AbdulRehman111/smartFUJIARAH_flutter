import 'dart:convert';
import 'dart:io' show File, HandshakeException, Platform;
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/helper/custom_helper.dart';
import 'package:smartfujairah/core/security/client_attestation_service.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';
import 'package:smartfujairah/models/building_permit_model.dart';

import 'package:smartfujairah/models/manjami_model.dart';
import 'package:smartfujairah/models/my_request_model.dart';
import 'package:smartfujairah/models/notification_model.dart';
import 'package:smartfujairah/models/shake_report_model.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/models/building_project_model.dart';
import 'package:smartfujairah/models/category_model.dart';
import 'package:smartfujairah/models/company_profile_model.dart';
import 'package:smartfujairah/models/complaint.dart';
import 'package:smartfujairah/models/complaint_type_report_to_us.dart';
import 'package:smartfujairah/models/contact_us_model.dart';
import 'package:smartfujairah/models/crm_file_model.dart';
import 'package:smartfujairah/models/leave_request_model.dart';
import 'package:smartfujairah/models/plot_history_model.dart';
import 'package:smartfujairah/models/plot_model.dart';
import 'package:smartfujairah/models/profile_model.dart';
import 'package:smartfujairah/models/report_to_us_model.dart';
import 'package:smartfujairah/models/response_model.dart';
import 'package:smartfujairah/network/api_client.dart';
import 'package:smartfujairah/network/client_failure_reporter.dart';
import 'package:smartfujairah/network/pow_utils.dart';
import 'package:smartfujairah/network/token_service.dart';
import 'package:smartfujairah/core/store/application_config.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:smartfujairah/core/utils/common.dart';
import 'package:smartfujairah/providers/service_providers.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:xml/xml.dart' as xml;
import 'package:xml/xml.dart';
import 'package:smartfujairah/services/analytics_service.dart';
import 'package:xml2json/xml2json.dart';

class Apis {
  static final encryptedVendorPass = encryptVendorPassword(
    vendorPassword,
    AppConfig.encKey,
  );

  static Future<T> _trackApiCall<T>(
    String apiName,
    Future<T> Function() apiFunction,
  ) async {
    if (AnalyticsService.instance != null) {
      AnalyticsService.logEvent(
        'api_call',
        params: {'api': apiName, 'status': 'start'},
      );
    }

    try {
      final result = await apiFunction();

      if (AnalyticsService.instance != null) {
        AnalyticsService.logEvent(
          'api_call',
          params: {'api': apiName, 'status': 'success'},
        );
      }

      return result;
    } catch (e, stack) {
      if (AnalyticsService.instance != null) {
        AnalyticsService.logEvent(
          'api_call',
          params: {'api': apiName, 'status': 'fail'},
        );
      }
      AnalyticsService.logError(e, stack);
      rethrow;
    }
  }

  static Future<List<Category>> getCategoryList(String languageCode) async {
    return _trackApiCall('getCategoryList', () async {
      try {
        final lang = languageCode == 'en' ? 'en=GB' : 'ar=AE';
        final urll = '${Urls.fetchServiceCatalog}$lang';

        debugPrint("Dio Request URL: $urll");

        final response = await ApiClient.request(
          url: urll,
          type: ApiType.smartfujairah,
          method: "GET",
        );

        debugPrint("Dio Response code: ${response.statusCode}");

        if (response.statusCode == 200) {
          final List data = response.data is String
              ? jsonDecode(response.data)
              : response.data;
          return data.map((json) => Category.fromJson(json)).toList();
        } else {
          throw Exception(
            'Failed to load categories, Status code: ${response.statusCode}',
          );
        }
      } catch (e) {
        debugPrint("Dio Error fetching categories: $e");
        rethrow;
      }
    });
  }

  static Future<List<dynamic>> getServiceList(
    int packageId,
    String languageCode,
  ) async {
    return _trackApiCall('getServiceList', () async {
      try {
        final lang = languageCode == 'en' ? 'en=GB' : 'ar=AE';
        final url = '${Urls.fetchServiceList}/$packageId/$lang';

        final response = await ApiClient.request(
          url: url,
          type: ApiType.smartfujairah,
          method: "GET",
        );

        debugPrint("Dio Response code: ${response.statusCode}");

        if (response.statusCode == 200) {
          final List data = response.data is String
              ? jsonDecode(response.data)
              : response.data;
          return data;
        } else {
          throw Exception(
            'Failed to load services, Status code: ${response.statusCode}',
          );
        }
      } catch (e) {
        debugPrint("Dio Error fetching services: $e");
        rethrow;
      }
    });
  }

  /// Encrypt Customer ID

  static Future<String?> encryptCustomerId(String custID) async {
    return _trackApiCall('encryptCustomerId', () async {
      final stopwatch = Stopwatch()..start();

      final uri = Uri.parse(Urls.encryptUrl);

      final requestOptions = RequestOptions(
        path: uri.path,
        baseUrl: '${uri.scheme}://${uri.authority}',
        method: 'POST',
      );

      try {
        final response = await ApiClient.request(
          url: Urls.encryptUrl,
          type: ApiType.main,
          data: 'id=$custID',
          method: 'POST',
          options: Options(
            headers: {
              'Authorization':
                  'Basic ${base64Encode(utf8.encode('$encryptusername:$encryptpassword'))}',
            },
            contentType: Headers.formUrlEncodedContentType,
          ),
        );

        stopwatch.stop();

        final statusCode = response.statusCode ?? 0;

        if (statusCode == 200) {
          return response.data.toString();
        }

        ClientFailureReporter.recordHttpFailure(
          request: requestOptions,
          statusCode: statusCode,
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=encryptCustomerId status=$statusCode',
        );

        debugPrint('❌ Encryption request failed: HTTP $statusCode');
        return null;
      } catch (e, stack) {
        stopwatch.stop();

        debugPrint('❌ Encryption error: ${e.runtimeType}');
        debugPrint(stack.toString());

        if (e is DioException) {
          ClientFailureReporter.recordTransportFailure(
            request: e.requestOptions,
            error: e,
            duration: stopwatch.elapsed,
          );
        } else {
          ClientFailureReporter.recordTransportFailure(
            request: requestOptions,
            error: DioException(
              requestOptions: requestOptions,
              error: e,
              type: DioExceptionType.unknown,
            ),
            duration: stopwatch.elapsed,
          );
        }

        secureLog(
          'api.request_failed endpoint=encryptCustomerId '
          'error=${e.runtimeType}',
        );

        return null;
      }
    });
  }

  static Future<String?> getAreasList() async {
    return _trackApiCall('getAreasList', () async {
      const url = Urls.fetchAreaListAddressService;

      try {
        final response = await ApiClient.request(
          url: url,
          type: ApiType.main,
          method: "GET",
        );

        if (response.statusCode == 200) {
          final data = response.data is String
              ? response.data
              : response.data.toString();
          debugPrint(data);
          return data;
        } else {
          debugPrint('Error: ${response.statusCode}');
          return null;
        }
      } catch (e) {
        debugPrint('Error fetching areas: $e');
        return null;
      }
    });
  }

  static Future<String?> getBlocksList(String areaCode) async {
    return _trackApiCall('getBlocksList', () async {
      final url = '${Urls.fetchBlockListService}?loccode=$areaCode';

      try {
        final response = await ApiClient.request(
          url: url,
          type: ApiType.main,
          method: "GET",
        );

        if (response.statusCode == 200) {
          final data = response.data is String
              ? response.data
              : response.data.toString();
          debugPrint(data);
          return data;
        } else {
          debugPrint('Error fetching blocks: ${response.statusCode}');
          return null;
        }
      } catch (e) {
        debugPrint('Error in getBlocksList: $e');
        return null;
      }
    });
  }

  static Future<String?> getWhereAmI({
    required double latitude,
    required double longitude,
    required String language,
  }) async {
    try {
      final basicAuth =
          'Basic ${base64Encode(utf8.encode('$usernameAuth:$passwordAuth'))}';

      final response = await ApiClient.request(
        url: Urls.WhereAmI,
        type: ApiType.main,
        method: "POST",
        data: FormData.fromMap({
          "currentlongitude": longitude.toString(),
          "currentlatitude": latitude.toString(),
          "currentlocationen": "Current Location",
          "currentlocationar": "المكان الحالي",
          "userlanguage": language.toUpperCase(),
        }),
        options: Options(
          headers: {"Authorization": basicAuth, "Accept": "application/xml"},
          responseType: ResponseType.plain,
        ),
      );

      final raw = response.data.toString();

      return raw;
    } catch (e) {
      debugPrint("❌ API ERROR: $e");
      return null;
    }
  }

  static Future<String?> getMyAddressSearchService(
    String language,
    String locCode,
    String blockCode,
    String plotNo,
  ) async {
    return _trackApiCall('getMyAddressSearchService', () async {
      const url = Urls.fetchSearchMyPlot;

      final body = {
        "userlanguage": language,
        "loccode": locCode,
        "blockcode": blockCode,
        "plotno": plotNo,
      };
      final stopwatch = Stopwatch()..start();
      try {
        final response = await ApiClient.request(
          url: url,
          type: ApiType.main,
          method: 'POST',
          data: body,
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            responseType: ResponseType.plain,
          ),
        );
        stopwatch.stop();

        if (response.statusCode == 200) {
          debugPrint("✅ SearchMyPlot success response received");
          String xmlBody = response.data.toString();

          // Remove <string> wrapper if present
          xmlBody = xmlBody.replaceAll(RegExp(r'<[^>]*>'), '');

          // Decode first JSON layer
          final Map<String, dynamic> decoded = json.decode(xmlBody);

          // Extract nested "data" JSON string
          final Map<String, dynamic> innerData = json.decode(decoded["data"]);

          // Extract final KML JSON
          final List<dynamic> kmlList = json.decode(innerData["KmlFile"]);
          debugPrint("✅ SearchMyPlot success response received$kmlList");
          // Return serialized string (so caller can decode if needed)
          return json.encode(kmlList);
        } else {
          debugPrint("❌ SearchMyPlot error: ${response.statusCode}");
          return null;
        }
      } catch (e, stack) {
        stopwatch.stop();
        debugPrint("❌ Error in getMyAddressSearchService: $e");
        debugPrint(stack.toString());

        ClientFailureReporter.recordTransportFailure(
          request: RequestOptions(path: url, method: 'POST'),
          error: DioException(
            requestOptions: RequestOptions(path: url, method: 'POST'),
            error: e,
            type: DioExceptionType.unknown,
          ),
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=getMyAddressSearchService '
          'error=${e.runtimeType}',
        );

        return null;
      }
    });
  }

  // static Future<String?> getMyAddressSearchService(
  //   String language,
  //   String locCode,
  //   String blockCode,
  //   String plotNo,
  // ) async {
  //   return _trackApiCall('getMyAddressSearchService', () async {
  //     const url = Urls.fetchSearchMyPlot;

  //     final body = {
  //       "userlanguage": language,
  //       "loccode": locCode,
  //       "blockcode": blockCode,
  //       "plotno": plotNo,
  //     };

  //     final headers = {
  //       "Content-Type": "application/x-www-form-urlencoded",
  //       "Authorization":
  //           "Basic ${base64Encode(utf8.encode("$usernameAuth:$passwordAuth"))}",
  //     };

  //     try {
  //       final response = await ApiClient.request(
  //         url: url,
  //         data: body,
  //         type: ApiType.main,
  //         method: "POST",
  //         options: Options(
  //           headers: headers,
  //           contentType: Headers.formUrlEncodedContentType,
  //         ),
  //       );

  //       if (response.statusCode != 200) {
  //         debugPrint(
  //           "❌ SearchMyPlot error: ${response.statusCode}",
  //         );
  //         return null;
  //       }

  //       dynamic responseData = response.data;

  //       // ApiClient may return the response as a String or decoded JSON.
  //       if (responseData is String) {
  //         String xmlBody = responseData.trim();

  //         // Remove the XML declaration and <string> wrapper.
  //         xmlBody = xmlBody.replaceAll(
  //           RegExp(r'<\?xml[^>]*\?>', caseSensitive: false),
  //           '',
  //         );
  //         xmlBody = xmlBody.replaceAll(
  //           RegExp(r'</?string(?:\s[^>]*)?>', caseSensitive: false),
  //           '',
  //         );

  //         responseData = jsonDecode(xmlBody.trim());
  //       }

  //       if (responseData is! Map) {
  //         debugPrint("❌ SearchMyPlot: Invalid response format");
  //         return null;
  //       }

  //       final dynamic innerData = responseData['data'];

  //       if (responseData['Status']?.toString().toLowerCase() == 'error' ||
  //           innerData == null ||
  //           (innerData is String &&
  //               innerData.toLowerCase() == 'location not found')) {
  //         debugPrint("⚠️ SearchMyPlot: ${innerData ?? 'No data returned'}");
  //         return null;
  //       }

  //       final Map<String, dynamic> decodedInner = innerData is String
  //           ? jsonDecode(innerData) as Map<String, dynamic>
  //           : Map<String, dynamic>.from(innerData as Map);

  //       final dynamic kmlData = decodedInner['KmlFile'];

  //       if (kmlData == null) {
  //         debugPrint("❌ SearchMyPlot: KmlFile missing");
  //         return null;
  //       }

  //       final List<dynamic> kmlList = kmlData is String
  //           ? jsonDecode(kmlData) as List<dynamic>
  //           : List<dynamic>.from(kmlData as List);

  //       debugPrint("✅ SearchMyPlot data received: ${kmlList.length} items");
  //       return jsonEncode(kmlList);
  //     } on DioException catch (e) {
  //       debugPrint("❌ SearchMyPlot API error: ${e.message}");
  //       debugPrint("Status: ${e.response?.statusCode ?? 'N/A'}");
  //       return null;
  //     } catch (e, stack) {
  //       debugPrint("❌ Error in getMyAddressSearchService: $e");
  //       debugPrint(stack.toString());
  //       return null;
  //     }
  //   });
  // }

  static Future<User?> loginUser(
    String username,
    String password,
    bool isCustomer,
  ) async {
    return _trackApiCall('loginUser', () async {
      try {
        final url = isCustomer ? Urls.loginCustomer : Urls.loginCompany;

        debugPrint(
          '🔐 Login request: '
          'type=${isCustomer ? "Customer" : "Company"}',
        );

        final response = await ApiClient.request(
          url: url,
          type: ApiType.main,
          method: 'GET',
          query: {'username': username, 'password': password},
          options: Options(
            responseType: ResponseType.plain,
            validateStatus: (status) => true,
          ),
        );

        debugPrint('🔐 Login response status: ${response.statusCode}');

        if (response.statusCode != 200) {
          debugPrint('❌ Login failed: status=${response.statusCode}');
          return null;
        }

        try {
          final responseBody = response.data?.toString().trim() ?? '';

          if (responseBody.isEmpty) {
            debugPrint('❌ Empty login response');
            return null;
          }

          String jsonString;

          // Support legacy XML-wrapped JSON.
          if (responseBody.startsWith('<')) {
            final document = xml.XmlDocument.parse(responseBody);
            final stringNodes = document.findAllElements('string').toList();

            if (stringNodes.isEmpty) {
              debugPrint('❌ Login response has no XML string node');
              return null;
            }

            jsonString = stringNodes.first.innerText.trim();
          } else {
            jsonString = responseBody;
          }

          if (jsonString.isEmpty || jsonString.toLowerCase() == 'null') {
            debugPrint('❌ Invalid credentials: empty/null response');
            return null;
          }

          final dynamic decoded = jsonDecode(jsonString);

          Map<String, dynamic>? data;

          if (decoded is Map) {
            data = Map<String, dynamic>.from(decoded);
          } else if (decoded is List &&
              decoded.isNotEmpty &&
              decoded.first is Map) {
            data = Map<String, dynamic>.from(decoded.first as Map);
          }

          if (data == null || data.isEmpty) {
            debugPrint(
              '❌ Unexpected login response type: ${decoded.runtimeType}',
            );
            return null;
          }

          // Log keys only; never log picture data or credentials.
          debugPrint('🔑 Login response keys: ${data.keys.toList()}');

          // Find LastPasswordUpdateDate case-insensitively.
          dynamic rawPasswordUpdateDate;

          for (final entry in data.entries) {
            if (entry.key.toLowerCase() == 'lastpasswordupdatedate') {
              rawPasswordUpdateDate = entry.value;
              break;
            }
          }

          final String? lastPasswordUpdateDate;

          if (rawPasswordUpdateDate == null ||
              rawPasswordUpdateDate.toString().trim().isEmpty ||
              rawPasswordUpdateDate.toString().trim().toLowerCase() == 'null') {
            lastPasswordUpdateDate = null;
          } else {
            lastPasswordUpdateDate = rawPasswordUpdateDate.toString().trim();
          }

          final id = toSafeString(data['Id']);

          if (id.isEmpty || id == '0' || id == '-1') {
            debugPrint('❌ Login response contains invalid user ID');
            return null;
          }

          final encryptedId = await encryptCustomerId(id);

          final bioAccess = ApplicationConfig.getBioEncryptString(
            password,
            AppConfig.encKey,
          );

          final User user;

          if (isCustomer) {
            user = User(
              id: id,
              username: toSafeString(data['LoginName']),
              password: password,
              fullNameEn: toSafeString(data['FullNameEn']),
              fullNameAr: toSafeString(data['FullNameAr']),
              mobile: toSafeString(data['Mobile']),
              picture: toSafeString(data['Picture']),
              isCustomer: true,
              customerType: 'Customer',
              loginType: '0',
              nationalityId: toSafeString(data['NationalityId']),
              familyBookNo: toSafeString(data['FamilyBookNo']),
              cityNo: toSafeString(data['CityNo']),
              familyNo: toSafeString(data['FamilyNo']),
              familyNameEn: toSafeString(data['LastNameEn']),
              familyNameAr: toSafeString(data['LastNameAr']),
              idn: toSafeString(data['Idn']),
              uuid: '',
              email: toSafeString(data['Email']),
              customerTypeInt: '1',
              encryptedUserID: encryptedId ?? '',
              bioAccess: bioAccess,
              lastPasswordUpdateDate: lastPasswordUpdateDate,
            );
          } else {
            user = User(
              id: id,
              username: username,
              password: password,
              fullNameEn: toSafeString(data['CompanyName_En']),
              fullNameAr: toSafeString(data['CompanyName_Ar']),
              mobile: toSafeString(data['ContactPersonMobileNo']),
              picture: '',
              isCustomer: false,
              customerType: 'Company',
              loginType: '1',
              nationalityId: '',
              familyBookNo: '',
              cityNo: '',
              familyNo: '',
              familyNameEn: '',
              familyNameAr: '',
              idn: toSafeString(data['LicenseNO']),
              uuid: '',
              email: toSafeString(data['Email']),
              customerTypeInt: '0',
              encryptedUserID: encryptedId ?? '',
              bioAccess: bioAccess,
              lastPasswordUpdateDate: lastPasswordUpdateDate,
            );
          }

          debugPrint(
            '✅ Login user created: '
            'username=${user.username}, '
            'LastPasswordUpdateDate=$lastPasswordUpdateDate',
          );

          return user;
        } catch (e, stackTrace) {
          debugPrint('❌ Error parsing login response: $e');
          debugPrintStack(stackTrace: stackTrace);
          return null;
        }
      } on DioException catch (e) {
        debugPrint('❌ Login network error: ${e.message}');
        debugPrint('❌ Login HTTP status: ${e.response?.statusCode}');
        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ Login request error: $e');
        debugPrintStack(stackTrace: stackTrace);
        rethrow;
      }
    });
  }

  static Future<Map<String, dynamic>?> insertCustomer({
    required String idn,
    required String uuid,
    required String nameEn,
    required String nameAr,
    required String email,
    required String mobile,
    required String dob,
    required String nationalityEN,
    required String eidExpiry,
    required String gender,
    required String passExpiry,
    required String passNo,
  }) async {
    return _trackApiCall('insertCustomer', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.InsertCustomer_UAEPASS,
          type: ApiType.main,
          query: {
            'idn': idn,
            'uuid': uuid,
            'nameEn': nameEn,
            'mobile': mobile,
            'nameAr': nameAr,
            'email': email,
            'dob': dob,
            'nationalityEN': nationalityEN,
            'eidExpiry': eidExpiry,
            'gender': gender,
            'passExpiry': passExpiry,
            'passNo': passNo,
          },
        );

        if (response.statusCode != 200 || response.data == null) {
          return null;
        }

        return jsonDecode(response.data.toString()) as Map<String, dynamic>;
      } catch (e) {
        debugPrint("❌ insertCustomer API error: $e");
        return null;
      }
    });
  }

  static Future<bool> updateLoginStatusApi({
    required String customerID,
    required String deviceID,
    required bool loginStatus,
  }) async {
    return _trackApiCall('updateLoginStatusApi', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.updateLoginStatus,
          type: ApiType.main,
          query: {
            'customerID': normalizeEncrypted(customerID),
            'deviceID': deviceID,
            'loginStatus': loginStatus.toString(),
          },
        );

        debugPrint("updateLoginStatus status: ${response.statusCode}");

        if (response.statusCode != 200 || response.data == null) {
          return false;
        }

        final body = response.data.toString().trim();

        try {
          // ================= XML RESPONSE =================
          if (body.startsWith('<')) {
            final document = xml.XmlDocument.parse(body);
            final stringNode = document.findAllElements('string').first;
            final jsonString = stringNode.text;

            final data = jsonDecode(jsonString);
            return data['Status'] == "Success";
          }

          // ================= JSON RESPONSE =================
          if (body.startsWith('{')) {
            final data = jsonDecode(body);
            return data['Status'] == "Success";
          }

          debugPrint("Unknown login-status response format");
          return false;
        } catch (e) {
          debugPrint("❌ Parsing error: $e");
          return false;
        }
      } catch (e) {
        debugPrint("❌ updateLoginStatusApi error: $e");
        return false;
      }
    });
  }

  static Future<Map<String, dynamic>?> getLoginStatusApi({
    required String customerID,
  }) async {
    try {
      final encryptedId = normalizeEncrypted(customerID);

      debugPrint("LoginStatus API start");

      final response = await ApiClient.request(
        url: Urls.getLoginStatus,
        type: ApiType.main,
        query: {"customerId": encryptedId},
        options: Options(
          headers: {
            "Authorization":
                "Basic ${base64Encode(utf8.encode('$usernameAuth:$passwordAuth'))}",
            "Accept": "application/xml",
          },
          responseType: ResponseType.plain,
        ),
      );

      debugPrint("Status: ${response.statusCode}");

      if (response.data == null) {
        debugPrint("❌ RESPONSE IS NULL (server did not return data)");
        return null;
      }

      final body = response.data.toString().trim();

      debugPrint("LoginStatus response received");

      if (body.isEmpty || body == "null") {
        debugPrint("❌ EMPTY RESPONSE BODY");
        return null;
      }

      // ================= XML =================
      if (body.startsWith("<")) {
        final doc = xml.XmlDocument.parse(body);
        final stringElements = doc.findAllElements('string');
        if (stringElements.isEmpty) {
          debugPrint("❌ LoginStatus XML response has no string element");
          return null;
        }

        final jsonString = stringElements.first.innerText.trim();
        if (jsonString.isEmpty || jsonString == "null") {
          debugPrint("❌ LoginStatus XML response contains an empty payload");
          return null;
        }

        // debugPrint("📦 [EXTRACTED JSON STRING] => $jsonString");

        final decoded = jsonDecode(jsonString);

        if (decoded is List && decoded.isNotEmpty) {
          final first = decoded.first;

          if (first is Map<String, dynamic>) {
            return first;
          }
        }

        if (decoded is Map<String, dynamic>) {
          return decoded;
        }

        debugPrint("❌ Unexpected decoded type: ${decoded.runtimeType}");
        return null;
      }

      // ================= JSON =================
      if (body.startsWith("{")) {
        final decoded = jsonDecode(body);

        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }

      debugPrint("LoginStatus unknown response format");
      return null;
    } catch (e, st) {
      debugPrint("❌ [LOGIN STATUS ERROR] => $e");
      debugPrint("📍 STACKTRACE => $st");
      return null;
    }
  }

  static Future<List<dynamic>> getAllServices(String languageCode) async {
    return _trackApiCall('getAllServices', () async {
      final lang = languageCode == 'en' ? 'en=GB' : 'ar=AE';
      final url = '${BASEURLWALLET}AllServices/$lang';

      debugPrint('┌──────────────────────────────────────────');
      debugPrint('│ 🔍 [getAllServices]');
      debugPrint('│ 🌐 URL  : $url');
      debugPrint('│ 🗣️  Lang : $languageCode → $lang');
      debugPrint('│ 📡 Method: GET');
      debugPrint('└──────────────────────────────────────────');

      try {
        final response = await ApiClient.request(
          url: url,
          type: ApiType.wallet,
          method: 'GET',
        );

        debugPrint('┌──────────────────────────────────────────');
        debugPrint('│ ✅ [getAllServices] SUCCESS');
        debugPrint('│ 📡 Status : ${response.statusCode}');

        final dynamic responseData = response.data;
        List<dynamic> result;

        if (responseData is List) {
          result = responseData;
        } else if (responseData is String) {
          final decoded = jsonDecode(responseData);

          if (decoded is List) {
            result = decoded;
          } else {
            debugPrint('│ ⚠️ Unexpected response format');
            result = [];
          }
        } else {
          debugPrint(
            '│ ⚠️ Unexpected response type: '
            '${responseData.runtimeType}',
          );
          result = [];
        }

        debugPrint('│ 📋 Count  : ${result.length} services');

        if (result.isNotEmpty && result.first is Map) {
          debugPrint('│ 🔑 Keys   : ${(result.first as Map).keys.toList()}');
          debugPrint('│ 📄 First  : ${result.first}');
        }

        debugPrint('└──────────────────────────────────────────');

        return result;
      } on DioException catch (e) {
        debugPrint('┌──────────────────────────────────────────');
        debugPrint('│ ❌ [getAllServices] FAILED');
        debugPrint('│ 🔴 Type    : ${e.type}');
        debugPrint('│ 💬 Message : ${e.message}');
        debugPrint('│ 📡 Status  : ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('│ 🌐 URL     : ${e.requestOptions.uri}');
        debugPrint('│ 📄 Body    : [redacted]');
        debugPrint('└──────────────────────────────────────────');

        // Preserve the existing network/timeout fallback.
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.connectionError) {
          return [];
        }

        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ [getAllServices] Unexpected error: $e');
        debugPrint('📚 Stack: $stackTrace');
        rethrow;
      }
    });
  }

  /// AES Encrypt vendor password (like your JS function)
  static String encryptVendorPassword(String password, String key) {
    final aesKey = encrypt.Key.fromUtf8(
      key.padRight(32).substring(0, 32),
    ); // 256-bit key
    final iv = encrypt.IV.fromLength(16); // JS default: zero IV
    final encrypter = encrypt.Encrypter(
      encrypt.AES(aesKey, mode: encrypt.AESMode.ecb),
    );
    final encrypted = encrypter.encrypt(password, iv: iv);
    return Uri.encodeComponent(encrypted.base64); // URL encode
  }

  /// Dart equivalent of your JS API call

  static Future<Map<String, dynamic>?> getLRSReserveCodeResultService({
    required String userLanguage,
    required String reserveCode,
    required String userId,
    required String username,
    required String isFamilyMode,
    required String familyName,
    required String familyNameAr,
    bool useSimulator = false,
  }) async {
    return _trackApiCall('getLRSReserveCodeResultService', () async {
      try {
        // -------------------------------------------------
        // 1. SELECT URL
        // -------------------------------------------------

        final simulatorValue = useSimulator ? '1' : '0';

        final url = simulatorValue == '0'
            ? Urls.LrsReserveCodeResultService
            : Urls.LrsReserveCodeResultServiceSimulator;

        // -------------------------------------------------
        // 2. PREPARE PARAMETERS
        // -------------------------------------------------

        // Preserve the encrypted user ID exactly as supplied.
        final body = <String, String>{
          'requestmode': '',
          'vendoruser': vendorUsername,
          'vendorpass': encryptedVendorPass,
          'username': username,
          'reservecode': reserveCode,
          'isfamilymode': isFamilyMode,
          'familyname': familyName,
          'familynamear': familyNameAr,
          'userid': userId,
          'userlanguage': userLanguage,
          'isSimulator': simulatorValue,
        };

        debugPrint('');
        debugPrint('========== LRS REQUEST DEBUG ==========');
        debugPrint('URL: $url');
        debugPrint('Method: POST');
        debugPrint('Username: $username');
        debugPrint('User ID: $userId');
        debugPrint('User ID Length: ${userId.length}');
        debugPrint('Reserve Code: $reserveCode');
        debugPrint('Family Mode: $isFamilyMode');
        debugPrint('Family Name: $familyName');
        debugPrint('Language: $userLanguage');
        debugPrint('Simulator: $simulatorValue');
        debugPrint('=======================================');

        // -------------------------------------------------
        // 3. URL ENCODE FORM BODY
        // -------------------------------------------------

        final encodedBody = body.entries
            .map((entry) {
              return '${Uri.encodeQueryComponent(entry.key)}='
                  '${Uri.encodeQueryComponent(entry.value)}';
            })
            .join('&');

        // -------------------------------------------------
        // 4. FETCH JWT
        // -------------------------------------------------

        debugPrint('🔐 [LRS] Fetching JWT token...');

        final jwtToken = await TokenService.fetchToken();

        if (jwtToken == null || jwtToken.isEmpty) {
          debugPrint('❌ [LRS] JWT token unavailable.');

          return {
            'Results': 'Error',
            'StatusCode': 'AUTH_ERROR',
            'StatusMessage': 'Authentication failed. Please login again.',
            'StatusMessageAr': 'فشل المصادقة. يرجى تسجيل الدخول مرة أخرى.',
            'reserveList': <dynamic>[],
            'kmlList': <dynamic>[],
            'kmlPath': null,
          };
        }

        // -------------------------------------------------
        // 5. SEND REQUEST
        // -------------------------------------------------

        debugPrint('📤 [LRS] Sending URL-encoded request...');

        final response = await ApiClient.request(
          url: url,
          data: encodedBody,
          type: ApiType.main,
          method: 'POST',
          options: Options(
            headers: {
              'X-JWT-Token': jwtToken,
              'Content-Type': 'application/x-www-form-urlencoded',
              'Accept': 'text/plain',
            },
            responseType: ResponseType.plain,
          ),
        );

        debugPrint('📥 [LRS] HTTP Status: ${response.statusCode}');

        // -------------------------------------------------
        // 6. CHECK HTTP STATUS
        // -------------------------------------------------

        if (response.statusCode != 200) {
          return {
            'Results': 'Error',
            'StatusCode': 'HTTP_ERROR',
            'StatusMessage': 'HTTP ${response.statusCode}',
            'StatusMessageAr': '',
            'reserveList': <dynamic>[],
            'kmlList': <dynamic>[],
            'kmlPath': null,
          };
        }

        // -------------------------------------------------
        // 7. PARSE RESPONSE
        // -------------------------------------------------

        final rawBody = response.data?.toString().trim() ?? '';

        if (rawBody.isEmpty) {
          throw const FormatException('Empty response received from LRS API.');
        }

        final cleanedBody = rawBody
            .replaceAll(RegExp(r'<\?xml[^>]*\?>', caseSensitive: false), '')
            .replaceAll(RegExp(r'<[^>]*>'), '')
            .trim();

        final decodedValue = jsonDecode(cleanedBody);

        if (decodedValue is! Map) {
          throw const FormatException(
            'Expected a JSON object in LRS response.',
          );
        }

        final decoded = Map<String, dynamic>.from(decodedValue);

        final results = decoded['Results']?.toString() ?? 'Unknown';

        // -------------------------------------------------
        // 8. EXTRACT RESPONSE DATA
        // -------------------------------------------------

        List<dynamic> reserveList = [];
        List<dynamic> kmlList = [];
        String? kmlPath;

        if (results == 'Success') {
          final reserveData = decoded['ReserveCodeRequest'];
          final kmlData = decoded['KmlFile'];

          if (reserveData is List) {
            reserveList = reserveData;
          } else if (reserveData is String && reserveData.trim().isNotEmpty) {
            final parsed = jsonDecode(reserveData);
            if (parsed is List) {
              reserveList = parsed;
            }
          }

          if (kmlData is List) {
            kmlList = kmlData;
          } else if (kmlData is String && kmlData.trim().isNotEmpty) {
            final parsed = jsonDecode(kmlData);
            if (parsed is List) {
              kmlList = parsed;
            }
          }

          if (kmlList.isNotEmpty && kmlList.first is Map) {
            kmlPath = kmlList.first['KMLPath']?.toString();
          }
        }

        // -------------------------------------------------
        // 9. LOG RESPONSE
        // -------------------------------------------------

        debugPrint('');
        debugPrint('========== LRS RESPONSE DEBUG ==========');
        debugPrint('Results: $results');
        debugPrint('StatusCode: ${decoded['StatusCode']}');
        debugPrint('Reservation Count: ${reserveList.length}');
        debugPrint('KML Count: ${kmlList.length}');
        debugPrint('========================================');

        // -------------------------------------------------
        // 10. RETURN RESPONSE
        // -------------------------------------------------

        return {
          'Results': results,
          'StatusCode': decoded['StatusCode'],
          'StatusMessage': decoded['StatusMessage'],
          'StatusMessageAr': decoded['StatusMessageAr'],
          'reserveList': reserveList,
          'kmlList': kmlList,
          'kmlPath': kmlPath,
          'rawResponse': decoded,
        };
      }
      // ---------------------------------------------------
      // DIO EXCEPTION
      // ---------------------------------------------------
      on DioException catch (e) {
        debugPrint('❌ [LRS] API ERROR');
        debugPrint('Type: ${e.type}');
        debugPrint('Message: ${e.message}');
        debugPrint('Status: ${e.response?.statusCode}');
        debugPrint('URL: ${e.requestOptions.uri}');

        String statusMsg = '';
        String statusMsgAr = '';
        String statusCode = 'HTTP_ERROR';

        if (e.response?.data != null) {
          try {
            final rawData = e.response!.data.toString();

            final cleaned = rawData
                .replaceAll(RegExp(r'<\?xml[^>]*\?>', caseSensitive: false), '')
                .replaceAll(RegExp(r'<[^>]*>'), '')
                .trim();

            final errorData = jsonDecode(cleaned);

            if (errorData is Map) {
              statusMsg = errorData['StatusMessage']?.toString() ?? '';
              statusMsgAr = errorData['StatusMessageAr']?.toString() ?? '';
              statusCode = errorData['StatusCode']?.toString() ?? 'HTTP_ERROR';
            }
          } catch (_) {
            debugPrint('⚠️ [LRS] Could not parse error response.');
          }
        }

        if (statusMsg.isEmpty) {
          switch (e.response?.statusCode) {
            case 404:
              statusMsg =
                  'Reservation not found. Please check the code and try again.';
              statusMsgAr = 'لم يتم العثور على الحجز. يرجى التحقق من الرقم والمحاولة مرة أخرى.';
              break;

            case 400:
              statusMsg = 'Invalid reservation code.';
              statusMsgAr = 'رقم الحجز غير صالح.';
              break;

            case 401:
            case 403:
              statusMsg = 'Authentication failed. Please login again.';
              statusMsgAr = 'فشل المصادقة. يرجى تسجيل الدخول مرة أخرى.';
              break;

            case 500:
              statusMsg = 'Server error. Please try again later.';
              statusMsgAr = 'خطأ في الخادم. يرجى المحاولة لاحقاً.';
              break;

            default:
              statusMsg = 'Something went wrong. Please try again later.';
              statusMsgAr = 'حدث خطأ ما. يرجى المحاولة لاحقاً.';
          }
        }

        return {
          'Results': 'Error',
          'StatusCode': statusCode,
          'StatusMessage': statusMsg,
          'StatusMessageAr': statusMsgAr,
          'reserveList': <dynamic>[],
          'kmlList': <dynamic>[],
          'kmlPath': null,
        };
      }
      // ---------------------------------------------------
      // GENERAL EXCEPTION
      // ---------------------------------------------------
      catch (e, stackTrace) {
        debugPrint('❌ [LRS] Unexpected error: $e');
        debugPrint('$stackTrace');

        return {
          'Results': 'Error',
          'StatusCode': 'UNKNOWN',
          'StatusMessage': 'Something went wrong. Please try again later.',
          'StatusMessageAr': 'حدث خطأ ما. يرجى المحاولة لاحقاً.',
          'reserveList': <dynamic>[],
          'kmlList': <dynamic>[],
          'kmlPath': null,
        };
      }
    });
  }

  static Future<Map<String, dynamic>?> getLRSReserveCodeResultServiceSimulator({
    required String userLanguage,
    required String reserveCode,
    required String userId,
    required String username,
    required String isFamilyMode,
    required String familyName,
    required String familyNameAr,
    bool useSimulator = true,
  }) async {
    return _trackApiCall('getLRSReserveCodeResultServiceSimulator', () async {
      try {
        final url = Urls.LrsReserveCodeResultService;

        final body = {
          'requestmode': '',
          'vendoruser': vendorUsername,
          'vendorpass': encryptedVendorPass,
          'username': username,
          'reservecode': reserveCode,
          'isfamilymode': isFamilyMode,
          'familyname': familyName,
          'familynamear': familyNameAr,
          'userid': userId,
          'userlanguage': userLanguage,
          'isSimulator': useSimulator ? '1' : '0',
        };

        debugPrint('📤 [LRS Simulator] Request started');
        debugPrint('📤 [LRS Simulator] URL: $url');
        debugPrint('📤 [LRS Simulator] Method: POST');
        debugPrint('📤 [LRS Simulator] Simulator: ${useSimulator ? '1' : '0'}');

        final jwtToken = await TokenService.fetchToken();

        if (jwtToken == null || jwtToken.isEmpty) {
          debugPrint('❌ [LRS Simulator] JWT token unavailable');

          return {
            'Results': 'Error',
            'StatusCode': 'AUTH_ERROR',
            'StatusMessage': 'Authentication failed. Please login again.',
            'StatusMessageAr': 'فشل المصادقة. يرجى تسجيل الدخول مرة أخرى.',
          };
        }

        final response = await ApiClient.request(
          url: url,
          data: FormData.fromMap(body),
          type: ApiType.main,
          method: 'POST',
          options: Options(
            headers: {
              'X-JWT-Token': jwtToken,
              'Content-Type': 'application/x-www-form-urlencoded',
              'Accept': 'text/plain',
            },
            responseType: ResponseType.plain,
          ),
        );

        debugPrint('📥 [LRS Simulator] Status: ${response.statusCode}');

        if (response.statusCode != 200) {
          debugPrint('❌ [LRS Simulator] HTTP error: ${response.statusCode}');

          return {
            'Results': 'Error',
            'StatusMessage': 'HTTP ${response.statusCode}',
            'StatusCode': 'HTTP_ERROR',
          };
        }

        final rawBody = response.data?.toString().trim() ?? '';

        // Remove the XML wrapper while preserving the JSON response.
        final cleanedBody = rawBody.replaceAll(RegExp(r'<[^>]*>'), '');

        final dynamic decodedValue = jsonDecode(cleanedBody);

        if (decodedValue is! Map) {
          throw const FormatException(
            'Expected a JSON object in LRS simulator response.',
          );
        }

        final decoded = Map<String, dynamic>.from(decodedValue);
        final results = decoded['Results'] ?? 'Unknown';

        List<dynamic> reserveList = [];
        List<dynamic> kmlList = [];
        String? kmlPath;

        if (results == 'Success') {
          final reserveData = decoded['ReserveCodeRequest'];
          final kmlData = decoded['KmlFile'];

          if (reserveData is List) {
            reserveList = reserveData;
          } else if (reserveData is String && reserveData.isNotEmpty) {
            final parsed = jsonDecode(reserveData);
            if (parsed is List) reserveList = parsed;
          }

          if (kmlData is List) {
            kmlList = kmlData;
          } else if (kmlData is String && kmlData.isNotEmpty) {
            final parsed = jsonDecode(kmlData);
            if (parsed is List) kmlList = parsed;
          }

          if (kmlList.isNotEmpty && kmlList.first is Map) {
            kmlPath = kmlList.first['KMLPath']?.toString();
          }
        }

        debugPrint('✅ [LRS Simulator] Results: $results');
        debugPrint(
          '📋 [LRS Simulator] Reservation count: ${reserveList.length}',
        );
        debugPrint('🗺️ [LRS Simulator] KML count: ${kmlList.length}');

        return {
          'Results': results,
          'StatusCode': decoded['StatusCode'],
          'StatusMessage': decoded['StatusMessage'],
          'StatusMessageAr': decoded['StatusMessageAr'],
          'reserveList': reserveList,
          'kmlList': kmlList,
          'kmlPath': kmlPath,
          'rawResponse': decoded,
        };
      } on DioException catch (e) {
        debugPrint('❌ [LRS Simulator] API ERROR');
        debugPrint('Type: ${e.type}');
        debugPrint('Message: ${e.message}');
        debugPrint('Status: ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('URL: ${e.requestOptions.uri}');
        debugPrint('Method: ${e.requestOptions.method}');

        return {
          'Results': 'Error',
          'StatusCode': 'HTTP_ERROR',
          'StatusMessage': 'Something went wrong. Please try again later.',
          'StatusMessageAr': 'حدث خطأ ما. يرجى المحاولة لاحقاً.',
        };
      } catch (e, stackTrace) {
        debugPrint('❌ [LRS Simulator] Exception: $e');
        debugPrint('$stackTrace');

        return {'Results': 'Exception', 'StatusMessage': e.toString()};
      }
    });
  }

  static Future<void> makePayment(String ref) async {
    try {
      // optional loader
      debugPrint("Loading payment for ref: $ref");

      const url = Urls.MakepaymentV3;
      // example: FujMun.Storage.URL.MakepaymentV3

      final data = {"transactionID": ref, "ServiceName": "", "fee": "0"};

      final response = await Dio().get(url, queryParameters: data);

      await makePaymentResponse(response.data);
    } catch (e) {
      debugPrint("Payment error: $e");
    }
  }

  static Future<void> makePaymentResponse(dynamic data) async {
    try {
      final responseText = data.toString();

      final document = XmlDocument.parse(responseText);

      final paymentUrl = document
          .findAllElements('string')
          .first
          .innerText
          .trim();

      debugPrint("Payment URL: $paymentUrl");

      if (await canLaunchUrl(Uri.parse(paymentUrl))) {
        await launchUrl(
          Uri.parse(paymentUrl),
          mode:
              LaunchMode.externalApplication, // same as InAppBrowser '_system'
        );
      } else {
        debugPrint("Invalid payment URL");
      }
    } catch (e) {
      debugPrint("Payment parse error: $e");
    }
  }

  static Future<List<UserPlot>> fetchUserPlots(
    String userId,
    String language,
  ) async {
    try {
      debugPrint("fetchUserPlots start");

      final response = await ApiClient.request(
        url: Urls.GetLRSUserPlotsDetailsService,
        type: ApiType.main,
        method: 'GET',
        query: {'userId': normalizeEncrypted(userId)},
      );

      debugPrint("GetLRSUserPlotsDetails status: ${response.statusCode}");

      if (response.statusCode != 200) {
        debugPrint("❌ Non-200 response received");
        throw Exception('Failed: ${response.statusCode}');
      }

      final raw = response.data?.toString() ?? '';

      // 🔍 Validate response
      if (raw.isEmpty) {
        debugPrint("❌ EMPTY RESPONSE");
        throw Exception('Empty response from server');
      }

      if (!raw.trim().startsWith('<')) {
        debugPrint("❌ NOT XML RESPONSE");
        debugPrint("👉 ACTUAL RESPONSE: $raw");
        throw Exception('Invalid XML response');
      }

      debugPrint("🧩 Parsing XML...");
      final xmlDoc = xml.XmlDocument.parse(raw);

      final stringNode = xmlDoc.findAllElements('string');
      debugPrint("🔎 XML <string> nodes found: ${stringNode.length}");

      if (stringNode.isEmpty) {
        throw Exception('Missing <string> node');
      }

      final jsonString = stringNode.first.text;
      debugPrint("📄 JSON STRING: $jsonString");

      if (jsonString.isEmpty) {
        throw Exception('Empty JSON in XML');
      }

      debugPrint("🧠 Decoding outer JSON...");
      final decoded = json.decode(jsonString);
      debugPrint("✅ OUTER JSON: $decoded");

      debugPrint("📊 Results status: ${decoded['Results']}");

      if (decoded['Results'] == 'Success' &&
          decoded['UserPlotSResults'] != null &&
          decoded['UserPlotSResults'].toString().isNotEmpty) {
        debugPrint("📦 Decoding UserPlotSResults...");

        final list = json.decode(decoded['UserPlotSResults']);

        debugPrint("📈 Parsed list length: ${list.length}");

        final List<UserPlot> result = [
          for (final e in list)
            UserPlot.fromJson(e as Map<String, dynamic>, language),
        ];

        debugPrint("✅ FINAL MODELS COUNT: ${result.length}");

        return result;
      }

      debugPrint("⚠️ No valid results found");
      return [];
    } catch (e, stack) {
      debugPrint("💥 fetchUserPlots ERROR: $e");
      debugPrint("📍 STACKTRACE: $stack");
      throw Exception('fetchUserPlots error: $e');
    }
  }

  static Future<ApiResult> callLRSReserveCodeProcessService(
    String reserveCode,
    String userId,
    String reserveStatus,
    String plotID,
  ) async {
    final stopwatch = Stopwatch()..start();

    final uri = Uri.parse(Urls.LrsReserveCodeProcessService);

    final requestOptions = RequestOptions(
      path: uri.path,
      baseUrl: '${uri.scheme}://${uri.authority}',
      method: 'POST',
    );

    try {
      final Map<String, String> requestData = {
        'requestmode': '',
        'reservecode': reserveCode,
        'userid': userId,
        'reservestatus': reserveStatus,
        'plotid': plotID,
      };

      final response = await ApiClient.request(
        url: uri.toString(),
        type: ApiType.main,
        data: requestData,
        method: 'POST',
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.plain,
        ),
      );

      stopwatch.stop();

      final statusCode = response.statusCode ?? 0;

      if (statusCode != 200) {
        ClientFailureReporter.recordHttpFailure(
          request: requestOptions,
          statusCode: statusCode,
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=LrsReserveCodeProcessService '
          'status=$statusCode',
        );

        return ApiResult(success: false, message: "Server error $statusCode");
      }

      final text = response.data.toString().toLowerCase();

      if (text.contains("success") || text.contains("processed")) {
        return ApiResult(
          success: true,
          message: "Request submitted successfully",
        );
      }

      return ApiResult(success: false, message: response.data.toString());
    } catch (e, stack) {
      stopwatch.stop();

      debugPrint(
        '❌ Error in callLRSReserveCodeProcessService: ${e.runtimeType}',
      );
      debugPrint(stack.toString());

      if (e is DioException) {
        ClientFailureReporter.recordTransportFailure(
          request: e.requestOptions,
          error: e,
          duration: stopwatch.elapsed,
        );
      } else {
        ClientFailureReporter.recordTransportFailure(
          request: requestOptions,
          error: DioException(
            requestOptions: requestOptions,
            error: e,
            type: DioExceptionType.unknown,
          ),
          duration: stopwatch.elapsed,
        );
      }

      secureLog(
        'api.request_failed endpoint=LrsReserveCodeProcessService '
        'error=${e.runtimeType}',
      );

      return ApiResult(
        success: false,
        message: "Unable to submit request. Please try again.",
      );
    }
  }

  static Future<void> callLRSCancelRequestService(
    String username,
    String password,
    String userId,
    String plotID,
    String reserveCode,
  ) async {
    final stopwatch = Stopwatch()..start();
    final uri = Uri.parse(Urls.getLRSCancelRequestService);

    final requestOptions = RequestOptions(
      path: uri.path,
      baseUrl: '${uri.scheme}://${uri.authority}',
      method: 'POST',
    );

    try {
      debugPrint('API call -> Cancel plot request');

      final Map<String, String> requestData = {
        'requestmode': '',
        'vendoruser': vendorUsername,
        'vendorpass': encryptedVendorPass,
        'username': username,
        'userpass': password,
        'userid': userId,
        'plotid': plotID,
        'reservecode': reserveCode,
      };

      debugPrint('Submitting LRS cancel request');

      final response = await ApiClient.request(
        url: uri.toString(),
        type: ApiType.main,
        data: requestData,
        method: 'POST',
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.plain,
        ),
      );

      stopwatch.stop();

      final statusCode = response.statusCode ?? 0;
      debugPrint('Response status: $statusCode');

      if (statusCode == 200) {
        debugPrint("Reservation processed successfully.");
      } else {
        ClientFailureReporter.recordHttpFailure(
          request: requestOptions,
          statusCode: statusCode,
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=LRSCancelRequestService '
          'status=$statusCode',
        );

        debugPrint("Error from server: $statusCode");
        throw Exception('Failed to process reservation');
      }
    } catch (e, stack) {
      stopwatch.stop();

      debugPrint('❌ Exception in LRSCancelRequestService: ${e.runtimeType}');
      debugPrint(stack.toString());

      // Report transport failures only; HTTP status failures are reported above.
      if (e is DioException) {
        ClientFailureReporter.recordTransportFailure(
          request: e.requestOptions,
          error: e,
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=LRSCancelRequestService '
          'error=${e.type.name} '
          'status=${e.response?.statusCode ?? 'none'}',
        );
      } else if (e is! Exception ||
          e.toString() != 'Exception: Failed to process reservation') {
        ClientFailureReporter.recordTransportFailure(
          request: requestOptions,
          error: DioException(
            requestOptions: requestOptions,
            error: e,
            type: DioExceptionType.unknown,
          ),
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=LRSCancelRequestService '
          'error=${e.runtimeType}',
        );
      }

      rethrow;
    }
  }

  static Future<String?> lrsPlotViewOnMapService(
    String schemeid,
    String plotID,
    String userlanguage,
  ) async {
    final stopwatch = Stopwatch()..start();
    final uri = Uri.parse(Urls.lrsPlotViewOnMapService);

    final requestOptions = RequestOptions(
      path: uri.path,
      baseUrl: '${uri.scheme}://${uri.authority}',
      method: 'POST',
    );

    try {
      debugPrint('API call -> View plot on map');

      final Map<String, String> requestData = {
        'requestmode': '',
        'vendoruser': vendorUsername,
        'vendorpass': encryptedVendorPass,
        'schemeid': schemeid,
        'userlanguage': userlanguage,
        'plotid': plotID,
      };

      debugPrint('Submitting plot map request');

      final response = await ApiClient.request(
        url: uri.toString(),
        type: ApiType.main,
        data: requestData,
        method: 'POST',
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.plain,
        ),
      );

      stopwatch.stop();

      final statusCode = response.statusCode ?? 0;
      debugPrint('Response status: $statusCode');

      if (statusCode != 200) {
        ClientFailureReporter.recordHttpFailure(
          request: requestOptions,
          statusCode: statusCode,
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=LrsPlotViewOnMapService '
          'status=$statusCode',
        );

        debugPrint("Error from server: $statusCode");
        return null;
      }

      // Parse XML
      final document = xml.XmlDocument.parse(response.data.toString());
      final innerJson = document.findAllElements('string').first.innerText;

      // Decode JSON inside XML
      final decoded = jsonDecode(innerJson);

      if (decoded['KmlFile'] != null) {
        final kmlList = jsonDecode(decoded['KmlFile']);

        if (kmlList.isNotEmpty && kmlList[0]['KMLPath'] != null) {
          final kmlPath = kmlList[0]['KMLPath'];
          debugPrint('✅ KML Path received');
          return kmlPath;
        }
      }

      debugPrint('⚠️ No KML path found in response.');
      return null;
    } catch (e, stack) {
      stopwatch.stop();

      debugPrint('❌ Exception in LrsPlotViewOnMapService: ${e.runtimeType}');
      debugPrint(stack.toString());

      if (e is DioException) {
        ClientFailureReporter.recordTransportFailure(
          request: e.requestOptions,
          error: e,
          duration: stopwatch.elapsed,
        );
      } else {
        ClientFailureReporter.recordTransportFailure(
          request: requestOptions,
          error: DioException(
            requestOptions: requestOptions,
            error: e,
            type: DioExceptionType.unknown,
          ),
          duration: stopwatch.elapsed,
        );
      }

      secureLog(
        'api.request_failed endpoint=LrsPlotViewOnMapService '
        'error=${e.runtimeType}',
      );

      rethrow;
    }
  }

  static String cleanJson(String input) {
    return input
        .replaceAll('\n', '')
        .replaceAll('\r', '')
        .replaceAll('\t', '')
        .replaceAll('\\\n', '')
        .replaceAll('  ', '')
        .trim();
  }

  static Future<List<PlotHistoryModel>> getLRSUserPlotHistory({
    required String plotId,
    required String userId,
    required String userLanguage,
  }) async {
    return _trackApiCall('getLRSUserPlotHistory', () async {
      try {
        const String url = Urls.GetLRSUserPlotHistoryService;

        final body = {'plotId': plotId, 'userId': userId};

        debugPrint('📤 [LRS Plot History] Submitting request...');
        debugPrint('📤 [LRS Plot History] URL: $url');
        debugPrint('📤 [LRS Plot History] Method: POST');

        final response = await ApiClient.request(
          url: url,
          data: FormData.fromMap(body),
          type: ApiType.main,
          method: 'POST',
          options: Options(responseType: ResponseType.plain),
        );

        debugPrint('📥 [LRS Plot History] HTTP Status: ${response.statusCode}');

        final responseBody = response.data?.toString() ?? '';

        // STEP 1: Parse XML.
        final xmlDoc = xml.XmlDocument.parse(responseBody);

        // STEP 2: Extract the JSON inside the XML.
        final rawJson = xmlDoc.rootElement.innerText;

        // STEP 3: Clean the JSON.
        final jsonString = Apis.cleanJson(rawJson);

        // STEP 4: Decode JSON.
        final decoded = json.decode(jsonString);

        if (decoded is! Map<String, dynamic>) {
          debugPrint('⚠️ [LRS Plot History] Unexpected response format.');
          return <PlotHistoryModel>[];
        }

        if (decoded['Results'] != 'Success') {
          debugPrint(
            '❌ [LRS Plot History] API returned an unsuccessful result.',
          );
          return <PlotHistoryModel>[];
        }

        // STEP 5: Decode the reservation history list.
        final reserveCodeRequest = decoded['ReserveCodeRequest'];

        if (reserveCodeRequest == null) {
          debugPrint('⚠️ [LRS Plot History] ReserveCodeRequest is missing.');
          return <PlotHistoryModel>[];
        }

        final List<dynamic> list = reserveCodeRequest is String
            ? json.decode(reserveCodeRequest) as List<dynamic>
            : reserveCodeRequest as List<dynamic>;

        // STEP 6: Map the response to models.
        final historyList = list
            .map(
              (item) => PlotHistoryModel.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            )
            .toList();

        debugPrint(
          '📌 [LRS Plot History] Parsed history count: ${historyList.length}',
        );

        return historyList;
      } on DioException catch (e) {
        debugPrint('❌ [LRS Plot History] Network error: ${e.message}');
        debugPrint(
          '❌ [LRS Plot History] HTTP status: ${e.response?.statusCode}',
        );
        return <PlotHistoryModel>[];
      } catch (e, stackTrace) {
        debugPrint('⚠️ [LRS Plot History] Error: $e');
        debugPrintStack(stackTrace: stackTrace);
        return <PlotHistoryModel>[];
      }
    });
  }

  static Future<Map<String, dynamic>?> getServiceDetails(
    String serviceId,
    String lang,
    String customerType,
    String serviceURL,
  ) async {
    return _trackApiCall('getServiceDetails', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.fullservicecatelogues,
          type: ApiType.smartfujairah,
          query: {'Id': serviceId},
        );

        debugPrint("getServiceDetails status: ${response.statusCode}");

        if (response.statusCode == 200 && response.data != null) {
          final data = response.data is String
              ? jsonDecode(response.data)
              : response.data;

          if (data is List && data.isNotEmpty) {
            return Map<String, dynamic>.from(data[0]);
          }

          debugPrint("No service data found");
          return null;
        }

        return null;
      } catch (e) {
        debugPrint("❌ getServiceDetails error: $e");
        return null;
      }
    });
  }

  // static Future<Map<String, dynamic>> requestStatusDetails({
  //   required String requestId,
  //   required String customerType,
  //   required String userId,
  // }) async {
  //   return _trackApiCall('requestStatusDetails', () async {
  //     try {
  //       debugPrint(
  //         'API call -> Track request $requestId by user $userId ($customerType)',
  //       );

  //       final Map<String, String> requestData = {
  //         'requestmode': '',
  //         'vendoruser': vendorUsername,
  //         'vendorpass': encryptedVendorPass,
  //         'requestid': requestId,
  //         'customertype': customerType,
  //         'cID': userId,
  //       };

  //       final uri = Uri.parse(Urls.RequestStatusDetails);

  //       final authHeader = base64Encode(
  //         utf8.encode("$usernameAuth:$passwordAuth"),
  //       );
  //       final headers = {
  //         "Content-Type": "application/x-www-form-urlencoded",
  //         "Authorization": "Basic $authHeader",
  //       };

  //       final response = await http.post(
  //         uri,
  //         headers: headers,
  //         body: requestData,
  //       );

  //       debugPrint('Response status: ${response.statusCode}');
  //       debugPrint('Response body: ${response.body}');

  //       if (response.statusCode != 200) {
  //         throw Exception(
  //           'Failed to fetch request details (${response.statusCode})',
  //         );
  //       }

  //       String raw = response.body.trim();

  //       // PERFECT FIX: Extract JSON inside <string>...</string>
  //       final regex = RegExp(r'<string[^>]*>(.*?)<\/string>', dotAll: true);
  //       final match = regex.firstMatch(raw);

  //       if (match != null) {
  //         raw = match.group(1)!.trim();
  //         debugPrint("Clean JSON Extracted: $raw");
  //       }

  //       return jsonDecode(raw);
  //     } catch (e) {
  //       debugPrint('Exception while calling RequestStatusDetails: $e');
  //       rethrow;
  //     }
  //   });
  // }

  static Future<Map<String, dynamic>?> requestStatusDetails({
    required String requestId,
    required String customerType,
    required String userId,
  }) async {
    return _trackApiCall('requestStatusDetails', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.RequestStatusDetails,
          type: ApiType.main,
          query: {
            'requestmode': '',
            'vendoruser': vendorUsername,
            'vendorpass': encryptedVendorPass,
            'requestid': requestId,
            'customertype': customerType,
            'cID': userId,
          },
        );

        debugPrint("request details status: ${response.statusCode}");

        if (response.statusCode == 200 && response.data != null) {
          String raw = response.data.toString().trim();

          // 🔥 Extract JSON from <string> XML wrapper
          final regex = RegExp(r'<string[^>]*>(.*?)<\/string>', dotAll: true);
          final match = regex.firstMatch(raw);

          if (match != null) {
            raw = match.group(1)!.trim();
            debugPrint("✅ Clean JSON: $raw");
          }

          return jsonDecode(raw) as Map<String, dynamic>;
        }

        return null;
      } catch (e) {
        debugPrint("❌ requestStatusDetails error: $e");
        return null;
      }
    });
  }

  static Future<List<NotificationModel>> fetchNotifications({
    required bool selectedLanguage,
    required String customerId,
    required String custType,
  }) async {
    return _trackApiCall('fetchNotifications', () async {
      try {
        String lang = selectedLanguage ? 'ar=AE' : 'en=GB';
        final url =
            '${Urls.getUserNotifications}/$customerId/$custType/notifications/$lang';
        debugPrint("Final API URL: $url");
        final response = await ApiClient.request(
          url: url,
          type: ApiType.smartfujairah,
        );
        // final response = await http
        //     .get(
        //       url,
        //       headers: {
        //         'Authorization':
        //             'Basic ${base64Encode(utf8.encode('$walletNewUsername:$walletNewPassword'))}',
        //       },
        //     )
        //     .timeout(const Duration(seconds: 15));

        debugPrint("Status Code: ${response.statusCode}");

        if (response.statusCode == 200) {
          final List<dynamic> data = jsonDecode(response.data);
          return data.map((json) => NotificationModel.fromJson(json)).toList();
        } else {
          throw Exception(
            'Failed to load notifications: ${response.statusCode}',
          );
        }
      } catch (e) {
        debugPrint('Error fetching notifications: $e');
        return [];
      }
    });
  }

  static Future<bool> readNotification(String id, String customerType) async {
    return _trackApiCall('readNotification', () async {
      try {
        final uri = Uri.parse(Urls.ReadNotification).replace(
          queryParameters: {'CustId': id, 'Customertype': customerType},
        );

        final headers = {
          'Authorization':
              'Basic ${base64Encode(utf8.encode('$usernameAuth:$passwordAuth'))}',
        };

        debugPrint("🔵 ReadNotification → $uri");

        final response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15));

        debugPrint("Status Code: ${response.statusCode}");

        if (response.statusCode != 200) return false;

        // -----------------------------
        // Parse <boolean>true</boolean>
        // -----------------------------
        final xmlDoc = xml.XmlDocument.parse(response.body);

        final booleanNode = xmlDoc.findAllElements('boolean');

        if (booleanNode.isEmpty) {
          debugPrint("❌ No <boolean> node found");
          return false;
        }

        final value = booleanNode.first.text.trim().toLowerCase();

        debugPrint("Parsed Boolean: $value");

        return value == "true"; // return success
      } catch (e) {
        debugPrint("❌ Error in readNotification: $e");
        return false;
      }
    });
  }

  // static Future<dynamic> getUserUploadFileHistoryRaw(
  //   String userId,
  //   String plotId,
  // ) async {
  //   return _trackApiCall('getUserUploadFileHistoryRaw', () async {
  //     final url = Uri.parse(Urls.GetUserUploadFileHistoryService)
  //         .replace(queryParameters: {'userid': userId, 'plotid': plotId});

  //     final authHeader = base64Encode(
  //       utf8.encode("$usernameAuth:$passwordAuth"),
  //     );
  //     final headers = {
  //       "Authorization": "Basic $authHeader",
  //       "Content-Type": "application/x-www-form-urlencoded",
  //     };
  //     debugPrint("❌ Error in url: $url");
  //     final response = await http.post(url, headers: headers);
  //     debugPrint("❌ Error in response: $response");
  //     if (response.statusCode != 200) {
  //       throw Exception('Failed to load user plots: ${response.statusCode}');
  //     }

  //     try {
  //       final xmlDoc = xml.XmlDocument.parse(response.body);
  //       final jsonString = xmlDoc.findAllElements('string').first.text;
  //       final decoded = json.decode(jsonString);

  //       // Return the raw decoded JSON response
  //       return decoded;
  //     } catch (e) {
  //       throw Exception('Error parsing XML/JSON response: $e');
  //     }
  //   });
  // }

  static Future<dynamic> getUserUploadFileHistoryRaw(
    String userId,
    String plotId,
  ) async {
    return _trackApiCall('getUserUploadFileHistoryRaw', () async {
      try {
        final url = Uri.parse(Urls.GetUserUploadFileHistoryService)
            .replace(queryParameters: {'userid': userId, 'plotid': plotId});

        debugPrint('📤 [UserUploadFileHistory] Fetching upload history...');
        debugPrint('📤 [UserUploadFileHistory] URL: $url');
        debugPrint('📤 [UserUploadFileHistory] Method: POST');

        final response = await ApiClient.request(
          url: url.toString(),
          type: ApiType.main,
          method: 'POST',
        );

        debugPrint('📥 [UserUploadFileHistory] Status: ${response.statusCode}');

        if (response.statusCode != 200) {
          debugPrint(
            '❌ [UserUploadFileHistory] HTTP error: ${response.statusCode}',
          );
          throw Exception(
            'Failed to load user upload file history: '
            '${response.statusCode}',
          );
        }

        dynamic data = response.data;

        // Handle XML returned as a string.
        if (data is String) {
          final xmlDoc = xml.XmlDocument.parse(data);
          final stringElements = xmlDoc.findAllElements('string');

          if (stringElements.isEmpty) {
            throw Exception('XML response does not contain a <string> element');
          }

          data = json.decode(stringElements.first.text);
        } else if (data is Map || data is List) {
          // ApiClient may already have decoded a JSON response.
          // Return it directly to preserve the existing behavior.
          return data;
        } else {
          throw Exception('Unexpected response type: ${data.runtimeType}');
        }

        // Return the decoded JSON response.
        return data;
      } on DioException catch (e) {
        debugPrint('❌ [UserUploadFileHistory] API ERROR');
        debugPrint('Type: ${e.type}');
        debugPrint('Message: ${e.message}');
        debugPrint('Status: ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('URL: ${e.requestOptions.uri}');
        debugPrint('Method: ${e.requestOptions.method}');
        debugPrint('Response: ${e.response?.data ?? 'N/A'}');
        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ [UserUploadFileHistory] ERROR: $e');
        debugPrint('$stackTrace');
        rethrow;
      }
    });
  }

  // -------------------- API Call --------------------

  static Future<List<Complaint>> fetchMyComplaintsApi({
    required String custID,
    required String customerType,
  }) async {
    return _trackApiCall('fetchMyComplaintsApi', () async {
      try {
        final url = '${Urls.ComplaintDetailsFazzah}/$custID/$customerType';

        debugPrint('📤 [My Complaints] Fetching complaints...');
        debugPrint('📤 [My Complaints] Method: GET');
        debugPrint('📤 [My Complaints] URL: $url');

        final response = await ApiClient.request(
          url: url,
          type: ApiType.wallet,
          method: 'GET',
          options: Options(
            headers: {'Accept': 'application/json'},
            validateStatus: (status) => true,
          ),
        );

        debugPrint('📥 [My Complaints] HTTP Status: ${response.statusCode}');

        if (response.statusCode == 200) {
          final dynamic responseData = response.data;

          final List<dynamic> data = responseData is String
              ? jsonDecode(responseData) as List<dynamic>
              : responseData as List<dynamic>;

          // Sort descending by submittedDate.
          data.sort((a, b) {
            final dateA = a['submittedDate'] != null
                ? DateTime.parse(a['submittedDate'].toString())
                : DateTime(0);

            final dateB = b['submittedDate'] != null
                ? DateTime.parse(b['submittedDate'].toString())
                : DateTime(0);

            return dateB.compareTo(dateA);
          });

          final complaints = data
              .map(
                (item) =>
                    Complaint.fromJson(Map<String, dynamic>.from(item as Map)),
              )
              .toList();

          debugPrint(
            '✅ [My Complaints] Loaded ${complaints.length} complaints.',
          );

          return complaints;
        }

        debugPrint('❌ [My Complaints] Request failed: ${response.statusCode}');

        return <Complaint>[];
      } catch (e, stackTrace) {
        debugPrint('❌ [My Complaints] Error: $e');
        debugPrintStack(stackTrace: stackTrace);
        return <Complaint>[];
      }
    });
  }

  static Future<List<ComplaintCategory>> fetchComplaintCategories() async {
    return _trackApiCall('fetchComplaintCategories', () async {
      try {
        final url = Urls.GetServiceCategories;

        debugPrint('📤 [ComplaintCategories] Fetching categories...');
        debugPrint('📤 [ComplaintCategories] URL: $url');
        debugPrint('📤 [ComplaintCategories] Method: POST');

        final response = await ApiClient.request(
          url: url,
          type: ApiType.smartfujairah,
          method: 'POST',
        );

        debugPrint('📥 [ComplaintCategories] Status: ${response.statusCode}');
        debugPrint('📥 [ComplaintCategories] Response: ${response.data}');

        if (response.statusCode != 200) {
          throw Exception(
            'Failed to fetch complaint categories: HTTP ${response.statusCode}',
          );
        }

        try {
          final dynamic responseData = response.data;
          dynamic decoded;

          // CASE 1: API already returned decoded JSON.
          if (responseData is List) {
            decoded = responseData;
          } else {
            final body = responseData.toString().trim();

            // CASE 2: API returned pure JSON.
            if (body.startsWith('{') || body.startsWith('[')) {
              decoded = jsonDecode(body);
            } else {
              // CASE 3: API returned XML containing JSON in <string>.
              final xmlDoc = xml.XmlDocument.parse('<root>$body</root>');

              final strings = xmlDoc.findAllElements('string');

              if (strings.isEmpty) {
                throw Exception('No <string> found in XML response.');
              }

              final jsonString = strings.first.text.trim();
              decoded = jsonDecode(jsonString);
            }
          }

          if (decoded is! List) {
            throw Exception('Expected a JSON array of complaint categories.');
          }

          return decoded
              .map<ComplaintCategory>(
                (item) => ComplaintCategory.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();
        } catch (e) {
          debugPrint('❌ [ComplaintCategories] Parsing error: $e');
          throw Exception('Parsing failure: $e');
        }
      } on DioException catch (e) {
        debugPrint('');
        debugPrint('❌ [ComplaintCategories] API ERROR');
        debugPrint('Type: ${e.type}');
        debugPrint('Message: ${e.message}');
        debugPrint('Status: ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('URL: ${e.requestOptions.uri}');
        debugPrint('Method: ${e.requestOptions.method}');
        debugPrint('Response: ${e.response?.data ?? 'N/A'}');

        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ [ComplaintCategories] ERROR: $e');
        debugPrint('$stackTrace');
        rethrow;
      }
    });
  }

  //*****Manjami start****//
  static Future<ManjamiBinResponse> getManjamiBinDetails({
    required String customerType,
    required String encryptedUserId,
  }) async {
    try {
      final response = await ApiClient.request(
        url: Urls.GetCustomerRole,
        type: ApiType.main,
        query: {'id': encryptedUserId, 'type': customerType},
      );
      debugPrint("GetCustomerRole status: ${response.statusCode}");
      if (response.statusCode != 200 || response.data == null) {
        throw Exception("Failed API: ${response.statusCode}");
      }

      final raw = response.data;
      dynamic decoded;

      if (raw is String) {
        final trimmed = raw.trim();

        if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
          decoded = jsonDecode(trimmed);
        } else if (trimmed.startsWith('<')) {
          final xml2json = Xml2Json();
          xml2json.parse(trimmed);
          decoded = jsonDecode(xml2json.toGData());
        } else {
          throw Exception("Unknown response format");
        }
      } else {
        decoded = raw;
      }

      //debugPrint("🔍 DECODED: $decoded");

      dynamic root;

      if (decoded is List) {
        root = decoded.isNotEmpty ? decoded.first : {};
      } else if (decoded is Map<String, dynamic>) {
        root = decoded['PostResponseCRMRoleDetails'] ?? decoded;
      } else {
        throw Exception("Invalid response structure");
      }

      final result = await ManjamiBinResponse.fromJsonAsync(
        Map<String, dynamic>.from(root),
      );

      return result;
    } catch (e, stackTrace) {
      debugPrint("❌ ERROR: $e");
      debugPrint("❌ STACKTRACE: $stackTrace");
      rethrow;
    }
  }

  static Future<LeaveRequestResponse> getMyLeaveRequests({
    required String encryptedUserId,
  }) async {
    try {
      final response = await ApiClient.request(
        url: Urls.getMyLeaveRequests,
        type: ApiType.main,
        query: {'userId': encryptedUserId},
      );
      debugPrint("🔍 response leave Requests: $response");
      if (response.statusCode != 200 || response.data == null) {
        throw Exception("Failed API: ${response.statusCode}");
      }

      final raw = response.data;
      dynamic decoded;

      if (raw is String) {
        final trimmed = raw.trim();

        if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
          decoded = jsonDecode(trimmed);
        } else if (trimmed.startsWith('<')) {
          final xml2json = Xml2Json();
          xml2json.parse(trimmed);
          decoded = jsonDecode(xml2json.toGData());
        } else {
          throw Exception("Unknown response format");
        }
      } else {
        decoded = raw;
      }

      //debugPrint("🔍 DECODED: $decoded");

      dynamic root;

      if (decoded is List) {
        root = decoded.isNotEmpty ? decoded.first : {};
      } else if (decoded is Map<String, dynamic>) {
        root = decoded['PostResponseCRMRoleDetails'] ?? decoded;
      } else {
        throw Exception("Invalid response structure");
      }

      final result = LeaveRequestResponse.fromJson(
        Map<String, dynamic>.from(root),
      );

      return result;
    } catch (e, stackTrace) {
      debugPrint("❌ ERROR: $e");
      debugPrint("❌ STACKTRACE: $stackTrace");
      rethrow;
    }
  }

  static Future<String?> uploadLeaveImage(File file) async {
    return _trackApiCall('uploadLeaveImage', () async {
      try {
        final uri = Uri.parse(Urls.uploadFiles);
        final formData = FormData.fromMap({
          'isLeave': '1',
          'file': await MultipartFile.fromFile(
            file.path,
            contentType: DioMediaType('image', 'jpeg'),
          ),
          'type': '0',
        });

        final response = await ApiClient.request(
          url: uri.toString(),
          type: ApiType.main,
          method: 'POST',
          data: formData,
          options: Options(
            headers: const {'Connection': 'close'},
            responseType: ResponseType.plain,
          ),
        );

        if (response.statusCode == 200) {
          // Your old JS did: r.response.slice(2, -2)
          final cleanedPath = response.data
              .toString()
              .replaceAll('"', '')
              .replaceAll('[', '')
              .replaceAll(']', '');

          debugPrint("Uploaded File Path: $cleanedPath");
          return cleanedPath;
        } else {
          debugPrint("Upload failed: ${response.statusCode}");
          return null;
        }
      } catch (e) {
        debugPrint("Upload error: $e");
        return null;
      }
    });
  }

  static Future<String?> uploadImageToServer(File imageFile) async {
    return _trackApiCall('uploadImageToServer', () async {
      try {
        final uri = Uri.parse(Urls.uploadFiles);
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(
            imageFile.path,
            contentType: DioMediaType('image', 'jpeg'),
          ),
          'type': '0',
        });

        final response = await ApiClient.request(
          url: uri.toString(),
          type: ApiType.main,
          method: 'POST',
          data: formData,
          options: Options(
            headers: const {'Connection': 'close'},
            responseType: ResponseType.plain,
          ),
        );

        debugPrint("📤 Upload Response: ${response.data}");

        if (response.statusCode == 200) {
          // Same like r.response.slice(2, -2)
          final cleanedPath = response.data
              .toString()
              .replaceAll('"', '')
              .replaceAll('[', '')
              .replaceAll(']', '');

          return cleanedPath;
        } else {
          return null;
        }
      } catch (e) {
        debugPrint("❌ Upload error: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> manjamiSubmitRequest({
    required String binTagId,
    required String userRole,
    required String campaignCode,
    required String deviceId,
  }) async {
    return _trackApiCall('manjamiSubmitRequest', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.CollectMyGarbageRequest,
          type: ApiType.main,
          query: {
            'BinTagID': binTagId,
            'deviceid': deviceId,
            'customerType': userRole,
            'campaignCode': campaignCode,
            'wasteType': '1',
          },
        );

        debugPrint("request details status: ${response.statusCode}");

        if (response.statusCode == 200 && response.data != null) {
          return jsonDecode(response.data.toString()) as Map<String, dynamic>;
        }

        return null;
      } catch (e) {
        debugPrint("❌ manjamiSubmitRequest error: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> updateCollectionLocation({
    required String userID,
    required String binTagId,
    required double locationX,
    required double locationY,
  }) async {
    return _trackApiCall('updateCollectionLocation', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.UpdateEmployeeBin,
          method: "GET",
          query: {
            'userid': userID,
            'LocationX': locationX.toString(),
            'LocationY': locationY.toString(),
            'binid': binTagId,
          },
        );

        if (response.statusCode == 200 && response.data != null) {
          return jsonDecode(response.data.toString());
        }

        debugPrint("❌ API failed => ${response.statusCode}");
        return null;
      } catch (e) {
        debugPrint("❌ ERROR => $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> getlastRequestFeedback({
    required String financeNo,
    required String requestTypeID,
    required String customerType,
    required String deviceID,
  }) async {
    return _trackApiCall('getlastRequestFeedback', () async {
      try {
        final encryptedFinance = normalizeEncrypted(financeNo);

        debugPrint("📌 [Feedback API] Request Started");
        debugPrint("📌 FinanceNo (raw): $financeNo");
        debugPrint("📌 FinanceNo (encrypted): $encryptedFinance");
        debugPrint("📌 RequestTypeID: $requestTypeID");
        debugPrint("📌 CustomerType: $customerType");
        debugPrint("📌 DeviceID: $deviceID");

        final response = await ApiClient.request(
          url: Urls.getlastRequestFeedback,
          type: ApiType.main,
          query: {
            'cID': encryptedFinance,
            'RequestTypeID': requestTypeID,
            'customerType': customerType,
            'deviceID': deviceID,
          },
        );

        debugPrint("[Feedback API] Status Code: ${response.statusCode}");

        if (response.statusCode == 200 && response.data != null) {
          try {
            final decoded =
                jsonDecode(response.data.toString()) as Map<String, dynamic>;

            return decoded;
          } catch (e) {
            debugPrint("❌ [Feedback API] JSON Decode Error: $e");

            return null;
          }
        }

        debugPrint("⚠️ [Feedback API] Empty or invalid response");
        return null;
      } catch (e, stack) {
        debugPrint("❌ [Feedback API] ERROR: $e");
        debugPrint("❌ [Feedback API] STACKTRACE: $stack");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> getLeaveTypes() async {
    return _trackApiCall('getLeaveTypes', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getLeaveType,
          type: ApiType.main,
        );

        debugPrint("request details status: ${response.statusCode}");

        if (response.statusCode == 200 && response.data != null) {
          return jsonDecode(response.data.toString()) as Map<String, dynamic>;
        }

        return null;
      } catch (e) {
        debugPrint("❌ getLeaveTypes error: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> sendServiceFeedBack({
    required String financeNo,
    required String requestTypeID,
    required String customerType,
    required String deviceID,
    required String feedback,
  }) async {
    return _trackApiCall('sendServiceFeedBack', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.ServiceRating,
          type: ApiType.main,
          method: "GET",
          query: {
            'customerId': normalizeEncrypted(financeNo),
            'reqId': requestTypeID,
            'customerType': customerType,
            'deviceID': deviceID,
            'feedback': feedback,
          },
        );

        debugPrint("📥 Status: ${response.statusCode}");
        debugPrint("📥 Data: ${response.data}");

        if (response.statusCode == 200) {
          return response.data is Map<String, dynamic>
              ? response.data
              : jsonDecode(response.data.toString());
        }

        debugPrint("❌ API failed: ${response.statusCode}");
        return null;
      } catch (e, stack) {
        debugPrint("❌ sendServiceFeedBack error: $e");
        debugPrint(stack.toString());
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> applyForIncentive({
    required String customerType,
    required String customerName,
    required String customerMobile,
    required String deviceId,
    required String userId,
    required String others,
    required String incentiveType,
  }) async {
    return _trackApiCall('applyForIncentive', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.Incentiverequest,
          type: ApiType.main,
          method: "GET",
          query: {
            'customerType': customerType,
            'deviceid': deviceId,
            'incentiveType': incentiveType,
            'others': others,
            'customerId': userId,
            'customerName': customerName,
            'customerMobile': customerMobile,
          },
        );

        debugPrint("📥 Status: ${response.statusCode}");
        debugPrint("📥 Data: ${response.data}");

        if (response.statusCode == 200) {
          return response.data is Map<String, dynamic>
              ? response.data
              : jsonDecode(response.data.toString());
        }

        debugPrint("❌ API call failed: ${response.statusCode}");
        return null;
      } catch (e, stack) {
        debugPrint("❌ applyForIncentive error: $e");
        debugPrint(stack.toString());
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> submitLeaveRequest({
    required DateTime startDate,
    required DateTime endDate,
    required String noOfDays,
    required String customerMobile,
    required String deviceId,
    required String userId,
    required String custIDCRM,
    required String customerName,
    required int leaveType,
    required String custTypeCRM,
    required String filepath,
  }) async {
    return _trackApiCall('submitLeaveRequest', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.leaverequest,
          type: ApiType.main,
          method: "GET",
          query: {
            'startDate': startDate.toIso8601String(),
            'endDate': endDate.toIso8601String(),
            'customerName': customerName,
            'deviceid': deviceId,
            'noOfDays': noOfDays,
            'custIDCRM': custIDCRM,
            'customerId': userId,
            'leaveType': leaveType.toString(),
            'customerMobile': customerMobile,
            'custTypeCRM': custTypeCRM,
            'filepath': filepath,
          },
        );

        debugPrint("📥 Status: ${response.statusCode}");
        debugPrint("📥 Data: ${response.data}");

        if (response.statusCode == 200) {
          return response.data is Map<String, dynamic>
              ? response.data
              : jsonDecode(response.data.toString());
        }

        return null;
      } catch (e, s) {
        debugPrint("❌ submitLeaveRequest error: $e");
        debugPrint("$s");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> getWasteTypesApi() async {
    return _trackApiCall('getWasteTypesApi', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getWasteTypes,
          type: ApiType.main,
        );

        if (response.statusCode == 200) {
          return response.data is Map<String, dynamic>
              ? response.data
              : jsonDecode(response.data.toString());
        }

        debugPrint("❌ WasteTypes API Error: ${response.statusCode}");
        return null;
      } catch (e) {
        debugPrint("❌ WasteTypes API Exception: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> getFoodTypesApi() async {
    return _trackApiCall('getFoodTypesApi', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getFoodType,
          type: ApiType.main,
        );

        if (response.statusCode == 200) {
          return response.data is Map<String, dynamic>
              ? response.data
              : jsonDecode(response.data.toString());
        }

        debugPrint("❌ FoodTypes API Error: ${response.statusCode}");
        return null;
      } catch (e) {
        debugPrint("❌ FoodTypes API Exception: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> submitCollectionRequest({
    required String deviceId,
    required String locationX,
    required String locationY,
    required String quantity,
    required String picturePath,
    required String customerId,
    required String customerName,
    required String customerMobile,
    required String customerType,
    required String wasteType,
    required String requestId,
  }) async {
    return _trackApiCall('submitCollectionRequest', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.submitCollectionRequest,
          type: ApiType.main,
          method: "GET",
          query: {
            'deviceid': deviceId,
            'locationX': locationX,
            'locationY': locationY,
            'quantity': quantity,
            'picturePath': jsonEncode([picturePath]),
            'customerId': customerId,
            'customerName': customerName,
            'customerMobile': customerMobile,
            'customerType': customerType,
            'wasteType': wasteType,
            'requestId': requestId,
          },
        );

        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          final decoded = jsonDecode(response.data);
          return decoded as Map<String, dynamic>;
        }
        return null;
      } catch (e) {
        return {"IsSucsess": false, "ErrorMessage": e.toString()};
      }
    });
  }

  static Future<Map<String, dynamic>?> getMyRequestsThinkGreen({
    required String custID,
    required String customerType,
  }) async {
    return _trackApiCall('getMyRequestsThinkGreen', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getMyRequests,
          type: ApiType.main,
          method: "GET",
          query: {
            'custID': normalizeEncrypted(custID),
            'custType': customerType,
          },
        );
        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          final decoded = jsonDecode(response.data);
          return decoded as Map<String, dynamic>;
        }
      } catch (e) {
        return null;
      }
      return null;
    });
  }

  static Future<Map<String, dynamic>?> getInspectorManjamiCollectionList({
    required String custID,
    required String requesttype,
  }) async {
    return _trackApiCall('get_inspector_ManjamiCollectionList', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getInspectorManjamiRequest,
          type: ApiType.main,
          method: "GET",
          query: {'userid': custID, 'requesttype': requesttype},
        );

        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          final decoded = jsonDecode(response.data);
          return decoded as Map<String, dynamic>;
        }
      } catch (e) {
        return null;
      }
      return null;
    });
  }

  static Future<Map<String, dynamic>?> getInspectorProcessedRequests({
    required String custID,
    required String year,
  }) async {
    return _trackApiCall('getInspectorProcessedRequests', () async {
      try {
        final response = await ApiClient.request(
          url:
              "${Urls.getInspectorProcessedRequests}?userid=$custID&year=$year",
          type: ApiType.main,
          method: "GET",
        );

        debugPrint(
          "Processed URL => ${Urls.getInspectorProcessedRequests}?userid=$custID",
        );

        debugPrint("Processed Response => ${response.data}");

        if (response.data is Map<String, dynamic>) {
          return response.data;
        }

        if (response.data is String) {
          return jsonDecode(response.data);
        }
      } catch (e, stack) {
        debugPrint("Processed Error: $e");
        debugPrint(stack.toString());
      }

      return null;
    });
  }

  static Future<Map<String, dynamic>?> getEmployeeBins() async {
    return _trackApiCall('getEmployeeBins', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getEmployeeBin,
          type: ApiType.main,
          method: "GET",
          query: {'payid': '0'},
        );

        debugPrint("EMPLOYEE BIN DATA => ${response.data}");

        if (response.data is Map<String, dynamic>) {
          return response.data as Map<String, dynamic>;
        }

        if (response.data is String) {
          final decoded = jsonDecode(response.data);

          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
        }

        return null;
      } catch (e, stack) {
        debugPrint("getEmployeeBins Error => $e");

        debugPrint(stack.toString());

        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> closeInspectorManjamiRequest({
    required String userId,
    required String locX,
    required String locY,
    required String locX1,
    required String locY1,
    required String quantity,
    required String reqId,
    required String financialNo,
  }) async {
    return _trackApiCall('close_inspector_Manjami_request', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.closeAssignment, // add this URL in Urls
          type: ApiType.main,
          method: "GET",
          query: {
            'userid': userId,
            'locX': locX,
            'locY': locY,
            'locX1': locX1,
            'locY1': locY1,
            'quantity': quantity,
            'reqid': reqId,
            'financialNo': financialNo,
          },
        );

        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          return jsonDecode(response.data);
        }
      } catch (e, stack) {
        debugPrint("Close Request API Error: $e");
        debugPrint(stack.toString());
      }

      return null;
    });
  }

  static Future<Map<String, dynamic>?> getApiNearestBins({
    required String locationX,
    required String locationY,
    required String wastetype,
  }) async {
    return _trackApiCall('getApiNearestBins', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.GetNearestBins,
          type: ApiType.main,
          method: "GET",
          query: {
            'locationX': locationX,
            'locationY': locationY,
            'wastetype': wastetype,
          },
        );

        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          final decoded = jsonDecode(response.data);
          return decoded as Map<String, dynamic>;
        }
      } catch (e) {
        return null;
      }
      return null;
    });
  }

  static Future<Map<String, dynamic>?> getApiNearestFridge({
    required String locationX,
    required String locationY,
  }) async {
    return _trackApiCall('getApiNearestFridge', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.GetNearestFridges,
          type: ApiType.main,
          method: "GET",
          query: {'locationX': locationX, 'locationY': locationY},
        );

        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          final decoded = jsonDecode(response.data);
          return decoded as Map<String, dynamic>;
        }
      } catch (e) {
        return null;
      }
      return null;
    });
  }

  static Future<Map<String, dynamic>?> getmyAuthorizedPersons({
    required String custID,
    required String customerType,
  }) async {
    return _trackApiCall('getmyAuthorizedPersons', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getmyAuthorizedPersons,
          type: ApiType.main,
          method: "GET",
          query: {
            'customerid': normalizeEncrypted(custID),
            'customertype': customerType,
          },
        );

        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          final decoded = jsonDecode(response.data);
          return decoded as Map<String, dynamic>;
        }
      } catch (e) {
        return null;
      }
      return null;
    });
  }

  static Future<Map<String, dynamic>?> addAuthorizedPersons({
    required String customerid,
    required String customertype,
    required String authPersonid,
    required String authPersonType,
  }) async {
    return _trackApiCall('addAuthorizedPersons', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.insertAuthorizedPersons,
          type: ApiType.main,
          method: "GET",
          query: {
            'customerid': customerid,
            'customertype': customertype,
            'AuthPersonid': authPersonid,
            'AuthPersonType': authPersonType,
          },
        );
        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          final decoded = jsonDecode(response.data);
          return decoded as Map<String, dynamic>;
        }
      } catch (e) {
        return {"IsSucsess": false, "ErrorMessage": e.toString()};
      }
      return null;
    });
  }

  static Future<Map<String, dynamic>?> getCollectionTotalStats({
    required String customerType,
    required String custID,
  }) async {
    return _trackApiCall('getCollectionTotalStats', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getCollectionTotalStats,
          type: ApiType.main,
          method: "GET",
          query: {
            'cID': normalizeEncrypted(custID),
            'customerType': customerType,
          },
        );

        final data = response.data;

        if (data is Map<String, dynamic>) {
          return data;
        }

        if (data is String) {
          final decoded = jsonDecode(data);

          if (decoded is Map<String, dynamic>) {
            return decoded;
          }

          return Map<String, dynamic>.from(decoded);
        }

        debugPrint("🚨 Unexpected API type: ${data.runtimeType}");
        return null;
      } catch (e) {
        debugPrint("🚨 API Exception: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> getCollectionTotalStatsWeekly({
    required String customerType,
  }) async {
    return _trackApiCall('getCollectionTotalStatsWeekly', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getCollectionTotalStats_Weekly, // ✅ correct endpoint
          type: ApiType.main,
          method: "GET",
          query: {
            //   'cID': normalizeEncrypted(custID), // ✅ required
            'customerType': customerType,
          },
        );

        if (response.data is Map<String, dynamic>) {
          return response.data;
        } else if (response.data is String) {
          try {
            final decoded = jsonDecode(response.data);
            return decoded as Map<String, dynamic>;
          } catch (e) {
            debugPrint("🚨 Failed to decode JSON string: $e");
            return null;
          }
        } else {
          debugPrint(
            "🚨 Unexpected response type: ${response.data.runtimeType}",
          );
          return null;
        }
      } catch (e, stack) {
        debugPrint("🚨 Weekly API Error: $e");
        debugPrint(stack.toString());
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> getCountsMainWeekly({
    required String role,
  }) async {
    return _trackApiCall('getCountsMainWeekly', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getCountsMainWeekly,
          type: ApiType.main,
          method: "GET",
          query: {'role': role},
        );

        final data = response.data;

        if (data is Map<String, dynamic>) {
          return data;
        }

        if (data is String) {
          final decoded = jsonDecode(data);

          if (decoded is Map<String, dynamic>) {
            return decoded;
          }

          return Map<String, dynamic>.from(decoded);
        }

        debugPrint("🚨 Unexpected Weekly Type: ${data.runtimeType}");
        return null;
      } catch (e) {
        debugPrint("🚨 getCountsMainWeekly error: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>?> getCountsMain({
    required String role,
  }) async {
    return _trackApiCall('getCountsMain_thinkgreen', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getCountsMain,
          type: ApiType.main,
          method: "GET",
          query: {'role': role},
        );

        if (response.data == null) {
          return {"IsSucsess": false, "ErrorMessage": "Empty response"};
        }

        // 🔥 Since Dio uses ResponseType.plain → data is String
        final raw = response.data.toString().trim();

        final decoded = jsonDecode(raw);

        // debugPrint("🔍 DECODED: $decoded");

        // ================= HANDLE STRUCTURE =================
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
        // If API returns array
        else if (decoded is List) {
          return {"IsSucsess": true, "data": decoded};
        } else {
          return {"IsSucsess": false, "ErrorMessage": "Invalid JSON structure"};
        }
      } catch (e, stack) {
        debugPrint("❌ ERROR: $e");
        debugPrint("❌ STACK: $stack");

        return {"IsSucsess": false, "ErrorMessage": e.toString()};
      }
    });
  }

  static Future<Map<String, dynamic>?> addSubscribeCampaign({
    required String customerid,
    required String customertype,
    required String customerName,
    required String campaignCode,
  }) async {
    return _trackApiCall('addSubscribeCampaign', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.addSubscribeCampaign,
          type: ApiType.main,
          method: "GET",
          query: {
            'customerid': normalizeEncrypted(customerid),
            'customertype': customertype,
            'customerName': customerName,
            'campaignCode': campaignCode,
          },
        );

        return response.data as Map<String, dynamic>;
      } catch (e) {
        return {"IsSucsess": false, "ErrorMessage": e.toString()};
      }
    });
  }
  //*****Manjami end****//

  static Future<List<Branches>> fetchBranches() async {
    return _trackApiCall('fetchBranches', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.GetServiceBranches,
          type: ApiType.main,
          method: "POST",
        );

        if (response.statusCode != 200) {
          throw Exception("HTTP Error: ${response.statusCode}");
        }

        String body = response.data.toString().trim();

        debugPrint("fetchBranches response received");

        // remove XML header safely
        if (body.startsWith("<?xml")) {
          final end = body.indexOf("?>");
          if (end != -1) {
            body = body.substring(end + 2).trim();
          }
        }

        final xmlDoc = XmlDocument.parse("<root>$body</root>");

        final jsonString = xmlDoc.findAllElements("string").first.text.trim();

        final decoded = jsonDecode(jsonString);

        if (decoded is! List) {
          throw Exception("Invalid branch format (not a list)");
        }

        return decoded
            .map((e) => Branches.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (e, stack) {
        debugPrint("❌ fetchBranches error: $e");
        debugPrint(stack.toString());
        throw Exception("Branch parsing failed: $e");
      }
    });
  }

  static Future<List<ComplaintMainCategory>>
  fetchComplaintMainCategories() async {
    return _trackApiCall('fetchComplaintMainCategories', () async {
      try {
        final url = Urls.getMainComplaint;

        debugPrint('📤 [Complaint Categories] Fetching main categories...');
        debugPrint('📤 [Complaint Categories] Method: GET');

        final response = await ApiClient.request(
          url: url,
          type: ApiType.wallet,
          method: 'GET',
          options: Options(
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            validateStatus: (status) => true,
          ),
        );

        debugPrint('📥 [Complaint Categories] Status: ${response.statusCode}');

        if (response.statusCode != 200) {
          throw Exception('Failed: ${response.statusCode}');
        }

        try {
          final body = response.data?.toString().trim() ?? '';

          if (body.isEmpty) {
            throw const FormatException('Empty response body');
          }

          dynamic decoded;

          // Direct JSON response.
          if (body.startsWith('{') || body.startsWith('[')) {
            decoded = json.decode(body);
          } else {
            // XML-wrapped JSON response.
            final xmlDoc = xml.XmlDocument.parse(body);
            final stringNodes = xmlDoc.findAllElements('string');

            if (stringNodes.isEmpty) {
              throw const FormatException(
                'XML response does not contain a string element',
              );
            }

            decoded = json.decode(stringNodes.first.innerText.trim());
          }

          if (decoded is! List) {
            throw const FormatException(
              'Expected a JSON list of complaint categories',
            );
          }

          return decoded
              .map(
                (item) => ComplaintMainCategory.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();
        } catch (e) {
          debugPrint('❌ [Complaint Categories] Parsing error: $e');
          throw Exception('Parsing failure: $e');
        }
      } on DioException catch (e) {
        debugPrint('❌ [Complaint Categories] Network error: ${e.message}');
        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ [Complaint Categories] Error: $e');
        debugPrintStack(stackTrace: stackTrace);
        rethrow;
      }
    });
  }

  static Future<List<SubCategory>> getSubCategoriesAPI(
    String mainCategoryId,
  ) async {
    return _trackApiCall('getSubCategoriesAPI', () async {
      try {
        final url = '${Urls.getSubCompaint}/$mainCategoryId';

        debugPrint('📤 [Sub Categories] Fetching subcategories...');
        debugPrint('📤 [Sub Categories] Method: GET');

        final response = await ApiClient.request(
          url: url,
          type: ApiType.wallet,
          method: 'GET',
          options: Options(
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            validateStatus: (status) => true,
          ),
        );

        debugPrint('📥 [Sub Categories] HTTP Status: ${response.statusCode}');

        if (response.statusCode != 200) {
          throw Exception('Failed: ${response.statusCode}');
        }

        try {
          final body = response.data?.toString().trim() ?? '';

          if (body.isEmpty) {
            throw const FormatException('Empty response body');
          }

          dynamic decoded;

          // Direct JSON response.
          if (body.startsWith('{') || body.startsWith('[')) {
            decoded = json.decode(body);
          } else {
            // XML-wrapped JSON response.
            final xmlDoc = xml.XmlDocument.parse(body);
            final stringNodes = xmlDoc.findAllElements('string');

            if (stringNodes.isEmpty) {
              throw const FormatException(
                'XML response does not contain a string element',
              );
            }

            decoded = json.decode(stringNodes.first.innerText.trim());
          }

          if (decoded is! List) {
            throw const FormatException(
              'Expected a JSON list of subcategories',
            );
          }

          return decoded
              .map(
                (item) => SubCategory.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();
        } catch (e) {
          debugPrint('❌ [Sub Categories] Parsing error: $e');
          throw Exception('Parsing failure: $e');
        }
      } on DioException catch (e) {
        debugPrint('❌ [Sub Categories] Network error: ${e.message}');
        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ [Sub Categories] Error: $e');
        debugPrintStack(stackTrace: stackTrace);
        rethrow;
      }
    });
  }

  static Future<Map<String, dynamic>> getCustomerByEID(String eid) async {
    return _trackApiCall('getCustomerByEID', () async {
      try {
        final response = await ApiClient.request(
          url: "${Urls.GetCustomerbyIdn}?idn=$eid",
          method: "GET",
        );

        if (response.statusCode != 200) {
          throw Exception("API Failed: ${response.statusCode}");
        }

        final xmlBody = response.data.toString();

        // Parse XML safely
        final document = XmlDocument.parse(xmlBody);

        // Extract JSON string inside <string>
        final jsonString = document.rootElement.text;

        // Decode final JSON
        return jsonDecode(jsonString) as Map<String, dynamic>;
      } catch (e) {
        throw Exception("getCustomerByEID error: $e");
      }
    });
  }

  static Future<bool> sendOtpApi({
    required String userId,
    required String mobileNo,
    required String email,
    required String customerType,
  }) async {
    return _trackApiCall('sendOtpApi', () async {
      const tag = '📩 OTP_API';

      try {
        final cleanUserId = userId.replaceAll('"', '');

        final response = await ApiClient.request(
          url: Urls.GenerateLoginOtp,
          method: "GET",
          query: {
            'Cid': cleanUserId,
            'mobileNo': mobileNo,
            'Ctype': customerType,
            'email': email,
          },
        );

        debugPrint('$tag StatusCode: ${response.statusCode}');
        debugPrint('$tag Response: ${response.data}');

        final body = response.data.toString().toLowerCase();

        return response.statusCode == 200 && body.contains('true');
      } catch (e, st) {
        debugPrint('$tag Exception: $e');
        debugPrint('$tag StackTrace: $st');
        return false;
      }
    });
  }

  static Future<bool> verifyOtpApi({
    required String userId,
    required String otp,
    required String customerType,
  }) async {
    return _trackApiCall('verifyOtpApi', () async {
      const tag = '✅ OTP_VERIFY_API';

      try {
        final cleanUserId = userId.replaceAll('"', '');

        final response = await ApiClient.request(
          url: Urls.VerifyOtpCodeLogin,
          method: "GET",
          query: {'Typed_otp': otp, 'Cid': cleanUserId, 'Ctype': customerType},
        );

        debugPrint('$tag StatusCode: ${response.statusCode}');
        debugPrint('$tag Response: ${response.data}');

        final body = response.data.toString().toLowerCase();

        return response.statusCode == 200 && body.contains('true');
      } catch (e, st) {
        debugPrint('$tag Exception: $e');
        debugPrint('$tag StackTrace: $st');
        return false;
      }
    });
  }

  static Future<Map<String, dynamic>?> pushNotificationRegistrationPOW({
    required String deviceID,
    required String accessToken,
    required String custType,
    required String customerID,
    required String mobileNumber,
  }) async {
    return _trackApiCall('pushNotificationRegistrationPOW', () async {
      try {
        // 1. Request a fresh PoW challenge.
        final challengeResponse = await ApiClient.request(
          url: Urls.getPowChallenge,
          method: 'GET',
        );

        if (challengeResponse.statusCode != 200) {
          debugPrint(
            'PoW challenge request failed: ${challengeResponse.statusCode}',
          );
          return null;
        }

        final challengeData = safeDecode(challengeResponse.data);

        if (challengeData is! Map<String, dynamic>) {
          debugPrint('Invalid PoW challenge response.');
          return null;
        }

        final challenge = challengeData['Challenge']?.toString();

        final difficulty = int.tryParse(
          challengeData['Difficulty']?.toString() ?? '',
        );

        if (challenge == null || challenge.isEmpty || difficulty == null) {
          debugPrint('Missing challenge or difficulty.');
          return null;
        }

        // 2. Solve PoW in background isolate.
        final nonce = await runClientSidePow(challenge, difficulty);

        debugPrint('PoW challenge solved successfully.');

        // 3. Prepare customer ID.
        final cleanUserId = customerID.replaceAll('"', '');

        // 4. Submit as individual parameters.
        // This preserves the existing ASP.NET action signature.
        final response = await ApiClient.request(
          url: Urls.PushNotificationRegistrationPOW,
          type: ApiType.main,
          method: 'GET',
          query: {
            'customerID': cleanUserId,
            'customerType': custType,
            'deviceId': deviceID,
            'accessToken': accessToken,
            'mobileNumber': mobileNumber,
            'challenge': challenge,
            'nonce': nonce,
          },
        );

        debugPrint('Push registration status: ${response.statusCode}');

        if (response.statusCode != 200) {
          debugPrint('Push registration HTTP request failed.');
          return null;
        }

        // ASP.NET returns serialized JSON as a string.
        dynamic data = safeDecode(response.data);

        if (data is String) {
          data = safeDecode(data);
        }

        if (data is! Map<String, dynamic>) {
          debugPrint('Invalid registration response format.');
          return null;
        }

        final isSuccess =
            data['IsSucsess'] == true ||
            data['IsSucsess']?.toString().toLowerCase() == 'true';

        final message = data['SuccessMessage']?.toString() ?? 'No message';

        debugPrint('Push registration result: $message');
        debugPrint('Push registration successful: $isSuccess');

        if (!isSuccess) {
          debugPrint('Push registration returned a business-level error.');
          return data;
        }

        return data;
      } catch (e, stack) {
        debugPrint('pushNotificationRegistrationPOW error: $e');
        debugPrint(stack.toString());
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>> checkReferenceNumber({
    required String referenceId,
    required String custID,
    required String customerType,
  }) async {
    return _trackApiCall('checkReferenceNumber', () async {
      try {
        final url = Urls.CheckRequestNumber;

        final queryParams = {
          'requestid': referenceId,
          'cID': custID,
          'customertype': customerType,
        };

        debugPrint('📤 [Reference Check] Submitting request...');
        debugPrint('📤 [Reference Check] Method: GET');

        final response = await ApiClient.request(
          url: url,
          type: ApiType.main,
          method: 'GET',
          query: queryParams,
          options: Options(
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
              'Accept': 'application/xml',
            },
            responseType: ResponseType.plain,
            validateStatus: (status) => true,
          ),
        );

        debugPrint('📥 [Reference Check] HTTP Status: ${response.statusCode}');

        if (response.statusCode == 200) {
          final responseBody = response.data?.toString() ?? '';

          // Parse XML response.
          final document = xml.XmlDocument.parse(responseBody);
          final stringNodes = document.findAllElements('string');

          if (stringNodes.isEmpty) {
            throw const FormatException(
              'XML response does not contain a string element',
            );
          }

          // Parse JSON inside <string>.
          final jsonString = stringNodes.first.innerText.trim();
          final decoded = json.decode(jsonString);

          if (decoded is! Map) {
            throw const FormatException(
              'Expected a JSON object in the XML response',
            );
          }

          final data = Map<String, dynamic>.from(decoded);

          // Log response keys only to avoid exposing potentially sensitive data.
          debugPrint(
            '🔹 [Reference Check] Response keys: ${data.keys.toList()}',
          );

          return data;
        }

        debugPrint('❌ [Reference Check] API error: ${response.statusCode}');

        throw Exception('API Error: ${response.statusCode}');
      } on DioException catch (e) {
        debugPrint('❌ [Reference Check] Network error: ${e.message}');
        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ [Reference Check] Error: $e');
        debugPrintStack(stackTrace: stackTrace);
        throw Exception('Reference check failed: $e');
      }
    });
  }
  // static Future<Map<String, dynamic>> checkReferenceNumber({
  //   required String referenceId,
  //   required String custID,
  //   required String customerType,
  // }) async {
  //   return _trackApiCall('checkReferenceNumber', () async {
  //     try {
  //       final url = Uri.parse(Urls.CheckRequestNumber);
  //       final authHeader = base64Encode(
  //         utf8.encode("$usernameAuth:$passwordAuth"),
  //       );

  //       final headers = {
  //         "Authorization": "Basic $authHeader",
  //         "Content-Type": "application/x-www-form-urlencoded",
  //         "Accept": "application/xml",
  //       };

  //       final queryParams = {
  //         "requestid": referenceId,
  //         "cID": custID,
  //         "customertype": customerType,
  //       };

  //       final response = await http.get(
  //         url.replace(queryParameters: queryParams),
  //         headers: headers,
  //       );

  //       if (response.statusCode == 200) {
  //         // Parse XML
  //         final document = xml.XmlDocument.parse(response.body);
  //         final stringNode = document.findAllElements('string').first;
  //         final jsonString = stringNode.text;

  //         // Parse JSON inside <string>
  //         final data = json.decode(jsonString) as Map<String, dynamic>;
  //         debugPrint("🔹 data Response => $data");
  //         return data; // includes Success, StatusMessage, etc.
  //       } else {
  //         throw Exception("API Error: ${response.statusCode}");
  //       }
  //     } catch (e) {
  //       throw Exception("Reference check failed: $e");
  //     }
  //   });
  // }

  static Future<List<dynamic>> getSuggestProjectsIdeas({
    required String deviceID,
  }) async {
    return _trackApiCall('getSuggestProjectsIdeas', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getSuggestProjects,
          type: ApiType.main,
          method: "GET",
          query: {"deviceID": deviceID},
        );

        if (response.statusCode != 200) {
          throw Exception("API Error: ${response.statusCode}");
        }

        final xmlBody = response.data.toString();

        final document = xml.XmlDocument.parse(xmlBody);
        final stringNode = document.findAllElements('string').first;
        final jsonString = stringNode.text;

        final List<dynamic> data = jsonDecode(jsonString);

        debugPrint("🔹 Ideas Response => $data");

        return data;
      } catch (e) {
        throw Exception("Reference check failed: $e");
      }
    });
  }

  static Future<List<dynamic>> getSuggestProjectsById({
    required String projectId,
  }) async {
    return _trackApiCall('getSuggestProjectsById', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getSuggestProjectById,
          type: ApiType.main,
          method: "GET",
          query: {"projectId": projectId},
        );

        debugPrint("getSuggestProjectsById status: ${response.statusCode}");

        if (response.statusCode != 200 || response.data == null) {
          return [];
        }

        final body = response.data.toString().trim();

        // -------------------------
        // CASE 1: JSON response
        // -------------------------
        if (body.startsWith('{') || body.startsWith('[')) {
          final decoded = jsonDecode(body);

          if (decoded is List) return decoded;
          if (decoded is Map<String, dynamic>) return [decoded];

          return [];
        }

        // -------------------------
        // CASE 2: XML response
        // -------------------------
        final document = xml.XmlDocument.parse(body);

        final projectNode =
            document.findAllElements('MSuggestedProject').isNotEmpty
            ? document.findAllElements('MSuggestedProject').first
            : null;

        if (projectNode != null) {
          final parsed = _xmlToMap(projectNode);

          debugPrint("🔹 PARSED XML => $parsed");

          return [parsed];
        }

        return [];
      } catch (e, stack) {
        debugPrint("❌ getSuggestProjectsById error: $e");
        debugPrint(stack.toString());
        return [];
      }
    });
  }

  static Map<String, dynamic> _xmlToMap(xml.XmlElement node) {
    final map = <String, dynamic>{};

    for (final element in node.children.whereType<xml.XmlElement>()) {
      map[element.name.local] = element.text.trim();
    }

    return map;
  }

  static Future<bool> createSuggestedProjectRating({
    required String projectId,
    required String ratingValue,
    required String deviceId,
  }) async {
    return _trackApiCall('createSuggestedProjectRating', () async {
      try {
        final uri = Uri.parse(Urls.createSuggestedProjectRating).replace(
          queryParameters: {
            'projectId': projectId,
            'ratingValue': ratingValue,
            'deviceId': deviceId,
          },
        );

        debugPrint('📤 [ProjectRating] URL: $uri');
        debugPrint('📤 [ProjectRating] Method: POST');

        final response = await ApiClient.request(
          url: uri.toString(),
          type: ApiType.main,
          method: 'POST',
        );

        debugPrint('📥 [ProjectRating] Status: ${response.statusCode}');
        debugPrint('📥 [ProjectRating] Response: ${response.data}');
        if (response.statusCode != 200) {
          debugPrint('❌ [ProjectRating] HTTP error: ${response.statusCode}');
          return false;
        }

        dynamic data = response.data;

        // Handle string response
        if (data is String) {
          data = data.trim();

          // API returns "1" for success
          if (data == '1') {
            return true;
          }

          // Handle JSON-encoded string responses if returned
          try {
            data = jsonDecode(data);
          } catch (_) {
            return false;
          }
        }

        // Preserve the existing API success contract
        if (data == 1) {
          return true;
        }

        if (data is Map) {
          return data['Success'] == true || data['success'] == true;
        }

        return false;
      } on DioException catch (e) {
        debugPrint('');
        debugPrint('❌ [ProjectRating] API ERROR');
        debugPrint('Type: ${e.type}');
        debugPrint('Message: ${e.message}');
        debugPrint('Status: ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('URL: ${e.requestOptions.uri}');
        debugPrint('Method: ${e.requestOptions.method}');
        debugPrint('Response: ${e.response?.data ?? 'N/A'}');

        return false;
      } catch (e, stackTrace) {
        debugPrint('❌ [ProjectRating] ERROR: $e');
        debugPrint('$stackTrace');
        return false;
      }
    });
  }

  static Future<List<dynamic>> getSuggestedProjectComments({
    required String projectId,
  }) async {
    return _trackApiCall('getSuggestedProjectComments', () async {
      final response = await ApiClient.request(
        url: Urls.getSuggestedProjectComments,
        method: "GET",
        query: {"projectId": projectId},
      );

      return parseApiResponse(response.data);
    });
  }

  static List<dynamic> parseApiResponse(dynamic responseData) {
    if (responseData == null) return [];

    final body = responseData.toString().trim();

    // -------------------------
    // ✅ JSON
    // -------------------------
    if (body.startsWith('{') || body.startsWith('[')) {
      final decoded = jsonDecode(body);

      if (decoded is List) return decoded;
      if (decoded is Map<String, dynamic>) return [decoded];

      return [];
    }

    // -------------------------
    // ✅ XML
    // -------------------------
    if (body.startsWith('<')) {
      final document = xml.XmlDocument.parse(body);
      final root = document.rootElement;

      // ✅ EMPTY XML: <ArrayOf... />
      if (root.children.whereType<xml.XmlElement>().isEmpty) {
        return [];
      }

      // -------------------------
      // ✅ CASE: <string>[JSON]</string>
      // -------------------------
      if (root.name.local.toLowerCase() == 'string') {
        final innerText = root.text.trim();

        if (innerText.startsWith('[') || innerText.startsWith('{')) {
          final decoded = jsonDecode(innerText);

          if (decoded is List) return decoded;
          if (decoded is Map<String, dynamic>) return [decoded];
        }
      }

      // -------------------------
      // ✅ CASE: XML LIST
      // -------------------------
      final children = root.children.whereType<xml.XmlElement>().toList();

      if (children.isNotEmpty && children.first.children.isNotEmpty) {
        return children.map((e) => _xmlToMap(e)).toList();
      }

      // -------------------------
      // ✅ CASE: SINGLE XML OBJECT
      // -------------------------
      return [_xmlToMap(root)];
    }

    return [];
  }

  static Future<CommentResponse> createSuggestedProjectComments({
    required String projectId,
    required String comment,
    required String userFullName,
    required String deviceId,
  }) async {
    return _trackApiCall('createSuggestedProjectComments', () async {
      final stopwatch = Stopwatch()..start();

      final uri = Uri.parse(Urls.createSuggestedProjectComments).replace(
        queryParameters: {
          'projectId': projectId,
          'userFullName': userFullName,
          'comment': comment,
          'deviceId': deviceId,
        },
      );

      try {
        debugPrint('📤 [ProjectComments] Submitting comment...');
        debugPrint('📤 [ProjectComments] URL: $uri');
        debugPrint('📤 [ProjectComments] Method: POST');

        final response = await ApiClient.request(
          url: uri.toString(),
          type: ApiType.main,
          method: 'POST',
        );

        stopwatch.stop();

        debugPrint('📥 [ProjectComments] Status: ${response.statusCode}');

        if (response.statusCode == 200 || response.statusCode == 201) {
          return CommentResponse(
            success: true,
            message: 'Comment submitted successfully',
          );
        }

        final requestOptions = RequestOptions(path: uri.path, method: 'POST');

        ClientFailureReporter.recordHttpFailure(
          request: requestOptions,
          statusCode: response.statusCode ?? 0,
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=createSuggestedProjectComments '
          'status=${response.statusCode}',
        );

        return CommentResponse(
          success: false,
          message:
              'Failed to submit comment. Server returned status: '
              '${response.statusCode}',
        );
      } on DioException catch (e, stack) {
        if (stopwatch.isRunning) {
          stopwatch.stop();
        }

        debugPrint('❌ [ProjectComments] API error: ${e.type}');
        debugPrint('Message: ${e.message}');
        debugPrint('Status: ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('URL: ${e.requestOptions.uri}');
        debugPrint('Response: ${e.response?.data ?? 'N/A'}');
        debugPrint(stack.toString());

        ClientFailureReporter.recordTransportFailure(
          request: e.requestOptions,
          error: e,
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=createSuggestedProjectComments '
          'error=${e.type}',
        );

        return CommentResponse(
          success: false,
          message: 'Error submitting comment',
        );
      } catch (e, stack) {
        if (stopwatch.isRunning) {
          stopwatch.stop();
        }

        debugPrint('❌ [ProjectComments] Error: ${e.runtimeType}');
        debugPrint(stack.toString());

        final requestOptions = RequestOptions(path: uri.path, method: 'POST');

        ClientFailureReporter.recordTransportFailure(
          request: requestOptions,
          error: DioException(
            requestOptions: requestOptions,
            error: e,
            type: DioExceptionType.unknown,
          ),
          duration: stopwatch.elapsed,
        );

        secureLog(
          'api.request_failed endpoint=createSuggestedProjectComments '
          'error=${e.runtimeType}',
        );

        return CommentResponse(
          success: false,
          message: 'Error submitting comment',
        );
      }
    });
  }

  static Future<String?> uploadIdeaFileToServer(File imageFile) async {
    return _trackApiCall('uploadIdeaFileToServer', () async {
      try {
        final uri = Uri.parse(Urls.uploadFilesMyIdea);
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(
            imageFile.path,
            contentType: DioMediaType('image', 'jpeg'),
          ),
          'type': '0',
        });

        final response = await ApiClient.request(
          url: uri.toString(),
          type: ApiType.main,
          method: 'POST',
          data: formData,
          options: Options(
            headers: const {'Connection': 'close'},
            responseType: ResponseType.plain,
          ),
        );

        debugPrint("📤 Upload Response: ${response.data}");

        if (response.statusCode == 200) {
          // Same like r.response.slice(2, -2)
          final cleanedPath = response.data
              .toString()
              .replaceAll('"', '')
              .replaceAll('[', '')
              .replaceAll(']', '');

          return cleanedPath;
        } else {
          return null;
        }
      } catch (e) {
        debugPrint("❌ Upload error: $e");
        return null;
      }
    });
  }

  static Future<Map<String, dynamic>> submitComplaintApi(
    Map<String, dynamic> payload,
  ) async {
    return _trackApiCall('submitComplaintApi', () async {
      try {
        // API URL
        final url = Urls.submitFazzaComplaints;

        debugPrint('📤 [Complaint] Submitting complaint...');
        debugPrint('📤 [Complaint] URL: $url');
        debugPrint('📤 [Complaint] Method: POST');

        // Debug payload without sensitive data or Base64 attachments.
        final debugPayload = Map<String, dynamic>.from(payload);

        for (final key in ['name', 'phoneNumber', 'customerId']) {
          if (debugPayload.containsKey(key)) {
            debugPayload[key] = '<redacted>';
          }
        }

        if (debugPayload['filesdata'] is List) {
          debugPayload['filesdata'] = (debugPayload['filesdata'] as List).map((
            item,
          ) {
            if (item is Map) {
              final file = Map<String, dynamic>.from(item);
              if (file.containsKey('file')) {
                file['file'] = '<base64 omitted>';
              }
              return file;
            }
            return item;
          }).toList();
        }

        debugPrint('📤 [Complaint] Payload: $debugPayload');

        // API CALL
        final response = await ApiClient.request(
          url: url,
          data: payload,
          type: ApiType.smartfujairah,
          method: "POST",
        );

        debugPrint('📥 [Complaint] Status: ${response.statusCode}');
        debugPrint('📥 [Complaint] Response: ${response.data}');

        // Handle HTTP errors
        if (response.statusCode != 200) {
          return {
            "success": false,
            "message":
                "HTTP ${response.statusCode}: Failed to submit complaint",
          };
        }

        dynamic data = response.data;

        // Handle string response
        if (data is String) {
          if (data.trim().startsWith("<")) {
            return {
              "success": false,
              "message": "Server returned HTML error (invalid route)",
            };
          }

          try {
            data = jsonDecode(data);
          } catch (_) {
            return {"success": false, "message": "Invalid server response"};
          }
        }

        if (data is! Map) {
          return {"success": false, "message": "Unexpected server response"};
        }

        if (data['Success'] == true || data['success'] == true) {
          return {
            "success": true,
            "message":
                data['Message'] ??
                data['message'] ??
                "Complaint submitted successfully",
          };
        } else {
          return {
            "success": false,
            "message":
                data['Message'] ?? data['message'] ?? "Submission failed",
          };
        }
      } on DioException catch (e) {
        debugPrint('');
        debugPrint('❌ [Complaint] API ERROR');
        debugPrint('Type: ${e.type}');
        debugPrint('Message: ${e.message}');
        debugPrint('Status: ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('URL: ${e.requestOptions.uri}');
        debugPrint('Method: ${e.requestOptions.method}');
        debugPrint('Response: ${e.response?.data ?? 'N/A'}');

        return {
          "success": false,
          "message": "Error: ${e.message ?? 'Network error'}",
        };
      } catch (e, stackTrace) {
        debugPrint('❌ [Complaint] ERROR: $e');
        debugPrint('$stackTrace');

        return {"success": false, "message": "Error: ${e.toString()}"};
      }
    });
  }

  static Future<bool> submitIdea({
    required String name,
    required String description,
    required String userName,
    required String phone,
    required String deviceId,
    required List attachments,
  }) async {
    return _trackApiCall('submitIdea', () async {
      try {
        // Convert attachments to JSON
        final String attachmentsJson = jsonEncode(attachments);

        // Build URL with query parameters
        final uri = Uri.parse(Urls.createSuggestedProjectSubmit).replace(
          queryParameters: {
            "projectName": name,
            "projectDescription": description,
            "userFullName": userName,
            "phoneNumer": phone,
            "deviceId": deviceId,
            "attachements": attachmentsJson,
          },
        );

        // Basic Auth

        debugPrint('');
        debugPrint('========== SUBMIT IDEA REQUEST ==========');
        debugPrint('📤 URL: $uri');
        debugPrint('📤 Method: POST');
        debugPrint('📤 Attachments count: ${attachments.length}');
        debugPrint('📤 Name: $name');
        debugPrint('📤 User: $userName');
        debugPrint('📤 Device ID: $deviceId');
        debugPrint('📤 Phone: <redacted>');
        debugPrint('📤 Description: $description');

        // Same calling pattern as Shake Report
        final response = await ApiClient.request(
          url: uri.toString(),
          data: null,
          type: ApiType.main,
          method: "POST",
        );

        debugPrint('');
        debugPrint('========== SUBMIT IDEA RESPONSE ==========');
        debugPrint('📥 Status: ${response.statusCode}');
        debugPrint('📥 URL: ${response.requestOptions.uri}');
        debugPrint('📥 Response: ${response.data}');

        return response.statusCode == 200;
      } on DioException catch (e) {
        debugPrint('');
        debugPrint('========== SUBMIT IDEA API ERROR ==========');
        debugPrint('❌ Type: ${e.type}');
        debugPrint('❌ Message: ${e.message}');
        debugPrint('❌ Status: ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('❌ URL: ${e.requestOptions.uri}');
        debugPrint('❌ Method: ${e.requestOptions.method}');
        debugPrint('❌ Response: ${e.response?.data ?? 'N/A'}');

        return false;
      } catch (e, stackTrace) {
        debugPrint('❌ Submit idea error: $e');
        debugPrint('$stackTrace');
        return false;
      }
    });
  }

  // =========================== WALLET ==========================//

  static Future<List<dynamic>> fetchLandOwnership({
    required String customerId,
    required int custType,
    required String lang,
  }) async {
    return _trackApiCall('fetchLandOwnership', () async {
      final url =
          '${Urls.fetchLandOwnership}/$customerId/$custType/lands/$lang';

      //debugPrint("📥 url: $url");

      final response = await ApiClient.request(
        url: url,
        type: ApiType.smartfujairah,
        method: "GET",
      );

      if (response.statusCode == 200) {
        final data = response.data is String
            ? jsonDecode(response.data)
            : response.data;
        return data;
      } else {
        throw Exception("Failed to load land ownership");
      }
    });
  }

  static Future<List<dynamic>> fetchRecommendedServices({
    required String customerId,
    required int custType,
    required String lang,
  }) async {
    final normalizedCustomerId = customerId.trim();
    if (normalizedCustomerId.isEmpty ||
        normalizedCustomerId.toLowerCase() == 'null' ||
        custType < 0) {
      return const [];
    }

    //0= customer in website and 1 = company in website
    final url =
        "${Urls.RecommendedServices}/$normalizedCustomerId/${custType == 1 ? 0 : 1}/$lang";

    //debugPrint("📥 URL: $url");

    try {
      final response = await ApiClient.request(
        url: url,
        type: ApiType.smartfujairah,
        method: "GET",
      );

      debugPrint("📡 Status Code: ${response.statusCode}");
      // debugPrint("📡 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        final data = response.data is String
            ? jsonDecode(response.data)
            : response.data;

        if (data is List) {
          return data;
        } else {
          debugPrint("⚠️ Unexpected response format");
          return [];
        }
      }

      if (response.statusCode == 404) {
        debugPrint("❌ 404 → Endpoint not found. Check API route.");
        return [];
      }

      throw Exception(
        "Failed to load recommended services | "
        "Status: ${response.statusCode} | Data: ${response.data}",
      );
    } catch (e) {
      debugPrint("❌ Error fetching recommended services: $e");
      rethrow;
    }
  }

  static Future<List<MyRequestModel>> fetchMyRequests({
    required String customerId,
    required int custType,
    required String lang,
  }) async {
    return _trackApiCall('fetchMyRequests', () async {
      try {
        final url =
            '${Urls.fetchWalletMyRequests}/$customerId/$custType/requestsgroup/${lang.toLowerCase()}';

        debugPrint('📤 [Wallet My Requests] Fetching requests...');
        debugPrint('📤 [Wallet My Requests] URL: $url');
        debugPrint('📤 [Wallet My Requests] Method: GET');

        final jwtToken = await TokenService.fetchToken();

        if (jwtToken == null || jwtToken.isEmpty) {
          throw Exception('Authentication failed. Please login again.');
        }

        final response = await ApiClient.request(
          url: url,
          type: ApiType.wallet,
          method: 'GET',
          options: Options(
            headers: {'X-JWT-Token': jwtToken, 'Accept': 'application/json'},
            receiveTimeout: const Duration(seconds: 15),
            sendTimeout: const Duration(seconds: 15),
            validateStatus: (status) => true,
          ),
        );

        debugPrint(
          '📥 [Wallet My Requests] HTTP Status: ${response.statusCode}',
        );

        if (response.statusCode == 200) {
          try {
            final dynamic responseData = response.data;

            final List<dynamic> data = responseData is String
                ? jsonDecode(responseData) as List<dynamic>
                : responseData as List<dynamic>;

            final requests = data
                .map(
                  (item) => MyRequestModel.fromJson(
                    Map<String, dynamic>.from(item as Map),
                  ),
                )
                .toList();

            debugPrint(
              '✅ [Wallet My Requests] Loaded ${requests.length} requests.',
            );

            return requests;
          } catch (e, stackTrace) {
            debugPrint('❌ [Wallet My Requests] Response parsing error: $e');
            debugPrintStack(stackTrace: stackTrace);
            throw Exception('Invalid response format: $e');
          }
        }

        debugPrint(
          '❌ [Wallet My Requests] Request failed: ${response.statusCode}',
        );

        throw Exception(
          'Failed to load requests, Status code: ${response.statusCode}',
        );
      } on DioException catch (e) {
        debugPrint('❌ [Wallet My Requests] Network error: ${e.message}');
        debugPrint(
          '❌ [Wallet My Requests] HTTP status: ${e.response?.statusCode}',
        );
        rethrow;
      } catch (e, stackTrace) {
        debugPrint('❌ [Wallet My Requests] Error: $e');
        debugPrintStack(stackTrace: stackTrace);
        rethrow;
      }
    });
  }

  // ── Submit to API ─────────────────────────────────────────────────
  static Future<Map<String, dynamic>> submitShakeReport(
    ShakeReportData data,
  ) async {
    return _trackApiCall('submitShakeReport', () async {
      try {
        final formData = FormData.fromMap({
          'user_id': (data.userId == 'guest' || data.userId.isEmpty)
              ? '0'
              : data.userId,
          'username': data.username,
          'full_name': data.fullName,
          'screen': data.screen.isNotEmpty ? data.screen : 'unknown_screen',

          'timestamp': data.timestamp,
          'device_id': data.deviceInfo?.deviceId ?? '',
          'comment': data.comment,
          'platform': data.deviceInfo?.platform ?? '',
          'os_version': data.deviceInfo?.osVersion ?? '',
          'device_model': data.deviceInfo?.deviceModel ?? '',
          'device_brand': data.deviceInfo?.deviceBrand ?? '',
          'app_version': data.deviceInfo?.appVersion ?? '',
          'build_number': data.deviceInfo?.buildNumber ?? '',
          'app_package': data.deviceInfo?.appPackage ?? '',
          'screen_resolution': data.deviceInfo?.screenResolution ?? '',
          'locale': data.deviceInfo?.locale ?? '',
          'package': data.deviceInfo!.appPackage,
          'app_name': AppConfig.appName,
          'user_contactNo': data.contactNumber,
          'logs': '',
          'user_email': data.email,

          if (data.screenshot != null)
            'screenshot': MultipartFile.fromBytes(
              data.screenshot!,
              filename:
                  'screenshot_${data.timestamp.replaceAll(':', '-').replaceAll(' ', '_')}.jpg',
              contentType: DioMediaType('image', 'jpeg'),
            ),
        });

        debugPrint('📤 [ShakeReport] Sending FormData to API...');
        debugPrint(
          '📤 [ShakeReport] FormData fields: ${formData.fields.map((e) => '${e.key}=${e.value.length > 50 ? '${e.value.substring(0, 50)}...' : e.value}').join(', ')}',
        );
        debugPrint(
          '📤 [ShakeReport] FormData files: ${formData.files.map((e) => '${e.key} (${e.value.filename}, ${e.value.length} bytes)').join(', ')}',
        );

        final response = await ApiClient.request(
          url: Urls.shakeReport,
          data: formData,
          method: "POST",
        );

        debugPrint('ShakeReport status: ${response.statusCode}');

        final body = jsonDecode(response.data);

        if (body['Success'] == true) {
          debugPrint(
            '✅ [ShakeReport] Report submitted successfully! ID: ${body['ReportId']}',
          );
          return {
            'success': true,
            'message': body['Message'] ?? 'Report submitted successfully',
            'reportId': body['ReportId'] ?? '',
          };
        } else {
          debugPrint('❌ [ShakeReport] API returned Success=false');
          debugPrint(
            '❌ [ShakeReport] Error message: ${body['Message'] ?? 'Unknown error'}',
          );
          return {
            'success': false,
            'message': body['Message'] ?? 'Failed to submit report',
          };
        }
      } on DioException catch (e) {
        debugPrint('');
        debugPrint('╔══════════════════════════════════════════════════╗');
        debugPrint('║         ❌  SHAKE REPORT API ERROR                ║');
        debugPrint('╠══════════════════════════════════════════════════╣');
        debugPrint('║  Type     : ${e.type}');
        debugPrint('║  Message  : ${e.message}');
        debugPrint('║  Status   : ${e.response?.statusCode ?? 'N/A'}');
        debugPrint('║  URL      : ${e.requestOptions.uri}');
        debugPrint('║  Method   : ${e.requestOptions.method}');
        debugPrint('║  Response : ${e.response?.data ?? 'N/A'}');
        debugPrint('╚══════════════════════════════════════════════════╝');

        String errorMsg = 'Network error';
        if (e.type == DioExceptionType.connectionTimeout) {
          errorMsg = 'Connection timeout - server took too long to respond';
        } else if (e.type == DioExceptionType.receiveTimeout) {
          errorMsg = 'Receive timeout - server took too long to send data';
        } else if (e.type == DioExceptionType.connectionError) {
          errorMsg = 'Connection error - check your internet connection';
        } else if (e.response?.statusCode == 401) {
          errorMsg = 'Unauthorized - please login again';
        } else if (e.response?.statusCode == 404) {
          errorMsg = 'API endpoint not found (404)';
        } else if (e.response?.statusCode == 500) {
          errorMsg = 'Server error (500) - please try again later';
        } else if (e.response?.statusCode != null) {
          errorMsg = 'Server error (${e.response!.statusCode})';
        }

        return {
          'success': false,
          'message': errorMsg,
          'error': e.message ?? '',
          'statusCode': e.response?.statusCode,
        };
      } catch (e, stackTrace) {
        debugPrint('');
        debugPrint('╔══════════════════════════════════════════════════╗');
        debugPrint('║      ❌  SHAKE REPORT UNEXPECTED ERROR            ║');
        debugPrint('╠══════════════════════════════════════════════════╣');
        debugPrint('║  Error : $e');
        debugPrint(
          '║  Stack : ${stackTrace.toString().split('\n').take(5).join('\n║  ')}',
        );
        debugPrint('╚══════════════════════════════════════════════════╝');

        return {
          'success': false,
          'message': 'Unexpected error: ${e.toString()}',
          'error': e.toString(),
        };
      }
    });
  }

  static Future<List<MyRequestModel>> fetchMyOldRequests({
    required String customerId,
    required int custType,
    required String lang,
    required String year,
  }) async {
    return _trackApiCall('fetchMyOldRequests', () async {
      final int customerIdInt = int.tryParse(customerId) ?? 0;
      final int yearInt = int.tryParse(year) ?? DateTime.now().year;

      // ✅ Correct — just a relative path string
      final url =
          '${Urls.fetchMyOldRequests}/$customerIdInt/$custType/$yearInt/requestsgroupList/${lang.toLowerCase()}';

      debugPrint("📥 URL: $url");

      final response = await ApiClient.request(
        url: url,
        type: ApiType.smartfujairah,
        method: "GET",
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data is String
            ? jsonDecode(response.data)
            : response.data;
        debugPrint("✅ response data: $data");
        return data
            .map((e) => MyRequestModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } else {
        debugPrint("❌ STATUS: ${response.statusCode}");
        debugPrint("❌ DATA: ${response.data}");
        throw Exception("Failed to load requests");
      }
    });
  }

  static Future<Map<String, dynamic>> GetRequestCommentsService({
    required String reqid,
  }) async {
    return _trackApiCall('GetRequestCommentsService_details', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.GetRequestCommentsService,
          method: "GET",
          query: {"reqid": reqid},
        );

        if (response.statusCode != 200) {
          throw Exception("API Error: ${response.statusCode}");
        }

        final xmlBody = response.data.toString();

        // Parse XML safely
        final document = xml.XmlDocument.parse(xmlBody);
        final stringNode = document.findAllElements('string').first;
        final jsonString = stringNode.text;

        final Map<String, dynamic> data =
            jsonDecode(jsonString) as Map<String, dynamic>;

        debugPrint("🔹 GetRequestCommentsService Response => $data");

        return data;
      } catch (e) {
        throw Exception("Reference check failed: $e");
      }
    });
  }

  static Future<BlockCheckResponse> checkCustomerBlockForService({
    required String customerId,
    required String licenseNo,
    required String customerType,
    required String msg,
  }) async {
    return _trackApiCall('checkCustomerBlockForService', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.IsCustomerBlockForService,
          type: ApiType.main,
          method: "GET",
          query: {
            "CustomerId": customerId,
            "licenseno": licenseNo,
            "type": customerType,
            "msg": msg,
          },
        );

        if (response.statusCode != 200) {
          throw Exception("API Error: ${response.statusCode}");
        }

        final xmlBody = response.data.toString();
        // print("🧾 FULL XML => $xmlBody");

        final document = xml.XmlDocument.parse(xmlBody);

        // ✅ PRIMARY: Check block flag
        final blockNode = document.findAllElements('IsCustomerBlockResponse');

        if (blockNode.isNotEmpty) {
          final value = blockNode.first.text.trim();

          return BlockCheckResponse(
            isBlocked: value == "1",
            message: value == "1" ? "Service is blocked" : "",
          );
        }

        // ✅ SECONDARY: Check message ONLY (but NOT auto-block)
        final stringNode = document.findAllElements('string');

        if (stringNode.isNotEmpty) {
          final message = stringNode.first.text.trim();

          return BlockCheckResponse(
            isBlocked: false, // ✅ NOT blocked
            message: message,
          );
        }

        // fallback
        return BlockCheckResponse(isBlocked: false, message: "");
      } catch (e) {
        throw Exception("Customer block check failed: $e");
      }
    });
  }

  static Future<Map<String, dynamic>> generatePinCodeFazzah({
    required String mobileNumber,
  }) async {
    return _trackApiCall('GeneratePinCodeFazzah', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.GeneratePinCodeFazzah,
          method: "GET",
          query: {"mobileNumber": mobileNumber},
        );

        if (response.statusCode != 200) {
          throw Exception("API Error: ${response.statusCode}");
        }

        final xmlBody = response.data.toString();

        // 🧾 Parse XML safely (same as your service)
        final document = xml.XmlDocument.parse(xmlBody);
        final stringNode = document.findAllElements('string').first;
        final jsonString = stringNode.text;

        final Map<String, dynamic> data =
            jsonDecode(jsonString) as Map<String, dynamic>;

        debugPrint("🔹 GeneratePinCodeFazzah Response => $data");

        return {
          "success": data["Status"] == "Success",
          "otp": data["data"],
          "message": data["text"] ?? "",
          "raw": data,
        };
      } catch (e) {
        throw Exception("OTP generation failed: $e");
      }
    });
  }

  static Future<Map<String, dynamic>?> getTradeLicenses({
    required String custID,
    required String customerType,
  }) async {
    try {
      final response = await ApiClient.request(
        url: Urls.getTradeLicenses,
        type: ApiType.main,
        method: 'GET',
        query: {'custID': normalizeEncrypted(custID), 'custType': customerType},
      );

      debugPrint(
        '🔍 [getTradeLicenses] runtimeType: ${response.data.runtimeType}',
      );

      dynamic decoded = response.data;

      // Unwrap double-encoded JSON: String → String → Map
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is String) decoded = jsonDecode(decoded);

      debugPrint('🔍 [getTradeLicenses] decoded type: ${decoded.runtimeType}');
      return decoded as Map<String, dynamic>;
    } catch (e) {
      debugPrint('🔍 [getTradeLicenses] error: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getPropertyDetails({
    required String custID,
    required String customerType,
  }) async {
    try {
      debugPrint(
        '🏠 [getPropertyDetails] custID=$custID custType=$customerType',
      );

      final response = await ApiClient.request(
        url: Urls.getPropertyDetails,
        type: ApiType.main,
        method: 'GET',
        query: {
          'custID': custID, // ← no normalizeEncrypted
          'custType': customerType,
        },
      );

      debugPrint(
        '🔍 [getPropertyDetails] runtimeType: ${response.data.runtimeType}',
      );

      dynamic decoded = response.data;
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is String) decoded = jsonDecode(decoded);

      debugPrint(
        '🔍 [getPropertyDetails] decoded type: ${decoded.runtimeType}',
      );
      return decoded as Map<String, dynamic>;
    } catch (e) {
      debugPrint('🔍 [getPropertyDetails] error: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getTradeLicenseCertificate({
    required String licenseNo,
  }) async {
    try {
      debugPrint('📄 getTradeLicenseCertificate → licenseNo=$licenseNo');
      final response = await ApiClient.request(
        url: Urls.getTradeLicensesCertificate,
        type: ApiType.main,
        method: 'GET',
        query: {'LicenseNo': licenseNo},
      );
      debugPrint('📄 raw response type: ${response.data.runtimeType}');
      dynamic decoded = response.data;
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is String) decoded = jsonDecode(decoded);
      debugPrint('📄 decoded: $decoded');
      return decoded as Map<String, dynamic>?;
    } catch (e) {
      debugPrint('❌ getTradeLicenseCertificate error: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getRentalDetails({
    required String custID,
    required String customerType,
  }) async {
    try {
      debugPrint('🏢 [getRentalDetails] custID=$custID custType=$customerType');

      final response = await ApiClient.request(
        url: Urls.getRentalDetails,
        type: ApiType.main,
        method: 'GET',
        query: {'custID': custID, 'custType': customerType},
      );

      debugPrint(
        '🔍 [getRentalDetails] runtimeType: ${response.data.runtimeType}',
      );

      dynamic decoded = response.data;
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is String) decoded = jsonDecode(decoded);

      debugPrint('🔍 [getRentalDetails] decoded type: ${decoded.runtimeType}');
      return decoded as Map<String, dynamic>;
    } catch (e) {
      debugPrint('🔍 [getRentalDetails] error: $e');
      return null;
    }
  }

  static Future<List<BuildingPermitModel>> fetchBuildingPermits({
    required String customerId,
    required int custType,
    required String lang,
  }) async {
    return _trackApiCall('fetchBuildingPermits', () async {
      try {
        final url =
            '${BASEURLWALLET}customer/$customerId/$custType/Permits/$lang';

        debugPrint('[BuildingPermits] Request started');
        debugPrint('[BuildingPermits] URL: $url');

        final jwtToken = await TokenService.fetchToken();

        if (jwtToken == null || jwtToken.isEmpty) {
          throw Exception('Authentication failed. Please login again.');
        }

        final response = await ApiClient.request(
          url: url,
          type: ApiType.wallet,
          method: 'GET',
          options: Options(
            headers: {'X-JWT-Token': jwtToken, 'Accept': 'application/json'},
            receiveTimeout: const Duration(seconds: 15),
            sendTimeout: const Duration(seconds: 15),
            validateStatus: (status) => true,
          ),
        );

        debugPrint('[BuildingPermits] Status: ${response.statusCode}');

        if (response.statusCode == 200) {
          final dynamic responseData = response.data;

          final List<dynamic> data = responseData is String
              ? jsonDecode(responseData) as List<dynamic>
              : responseData as List<dynamic>;

          final permits = data
              .map(
                (item) => BuildingPermitModel.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList();

          debugPrint('[BuildingPermits] Loaded ${permits.length} permits');

          return permits;
        }

        debugPrint('[BuildingPermits] Request failed: ${response.statusCode}');

        throw Exception('Failed to load permits: ${response.statusCode}');
      } on DioException catch (e) {
        debugPrint('[BuildingPermits] Network error: ${e.message}');
        debugPrint('[BuildingPermits] HTTP status: ${e.response?.statusCode}');
        rethrow;
      } catch (e, stackTrace) {
        debugPrint('[BuildingPermits] Error: $e');
        debugPrintStack(stackTrace: stackTrace);
        rethrow;
      }
    });
  }

  static Future<List<BuildingProjectModel>> fetchBuildingProjects({
    required String customerId,
    required String customerType,
  }) async {
    final url = '${Urls.buildingProject}/$customerId/$customerType';

    debugPrint("🏗️ [BuildingProjects] URL: $url");
    debugPrint("🏗️ [customerId] : $customerId");

    final response = await ApiClient.request(
      url: url,
      type: ApiType.smartfujairah,
      method: "GET",
    );

    debugPrint("🏗️ [BuildingProjects] Status: ${response.statusCode}");
    debugPrint("🏗️ [BuildingProjects] Raw response: ${response.data}");

    if (response.statusCode == 200) {
      final List data = response.data is String
          ? jsonDecode(response.data)
          : response.data;

      debugPrint("✅ [BuildingProjects] ${data.length} projects loaded");
      return data
          .map((e) => BuildingProjectModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception('Failed to load projects: ${response.statusCode}');
    }
  }

  static Future<ReportToUsResponse> submitReportToUs(
    ReportToUsRequest request,
  ) async {
    try {
      debugPrint('═══════════════════════════════════════════');
      debugPrint('📋 REPORT SUBMISSION - START');
      debugPrint('═══════════════════════════════════════════');
      const String apiUrl = Urls.reportToUs;

      final fileList = await buildFileList(request.files);
      debugPrint("Before JSON:");
      debugPrint(fileList[0]["FileBytes"]!.length.toString());

      final bodyMap = request.toJson(fileList);

      debugPrint("After toJson:");
      debugPrint(bodyMap["fileList"][0]["FileBytes"].length.toString());
      // final List<Map<String, String>> fileList = [];
      //final bodyMap = request.toJson(fileList);
      final data = json.encode(bodyMap);

      debugPrint('Report file count: ${bodyMap["fileList"]?.length}');
      debugPrint(
        '📤 TOTAL SIZE: ${(data.length / 1024).toStringAsFixed(0)} KB (${(data.length / (1024 * 1024)).toStringAsFixed(1)} MB)',
      );
      debugPrint('🌐 URL: $apiUrl');
      final start = DateTime.now();
      final response = await ApiClient.request(
        url: apiUrl,
        type: ApiType.wallet,
        method: "POST",

        data: data,

        // onSendProgress: (sent, total) {
        //   debugPrint("UPLOAD: ${(sent / total * 100).toStringAsFixed(0)}%");
        // },
      );
      debugPrint("API TIME: ${DateTime.now().difference(start).inSeconds}s");
      debugPrint('RESPONSE status: ${response.statusCode}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonData = response.data is String
            ? json.decode(response.data)
            : response.data;

        if (jsonData is Map) {
          return ReportToUsResponse.fromJson(
            Map<String, dynamic>.from(jsonData),
          );
        }
      }

      return ReportToUsResponse.failure('status_${response.statusCode}');
    } on DioException catch (e) {
      debugPrint('❌ DIO: ${e.type} | ${e.message}');
      debugPrint('   Status: ${e.response?.statusCode}');
      debugPrint('   Data: ${e.response?.data}');

      final msg = e.response?.data is Map
          ? '${e.response?.data?['message'] ?? ''}'
          : '';

      return ReportToUsResponse.failure(
        msg.isNotEmpty ? msg : 'connection_error',
      );
    } catch (e, stackTrace) {
      debugPrint('❌ ERROR: $e');
      debugPrint('   Stack: $stackTrace');
      return ReportToUsResponse.failure('unexpected_error');
    }
  }

  // ── Build File List for Report To Us ──
  static Future<List<Map<String, String>>> buildFileList(
    List<PlatformFile> files,
  ) async {
    final List<Map<String, String>> fileList = [];

    for (final file in files) {
      if (file.path == null) continue;

      final Uint8List? bytes = await compressImage(file.path!);

      if (bytes == null) continue;

      final base64Data = base64Encode(bytes);
      debugPrint("Length: ${base64Data.length}");
      debugPrint("First 100: ${base64Data.substring(0, 100)}");
      debugPrint("Last 100: ${base64Data.substring(base64Data.length - 100)}");
      debugPrint("base64Data:  $base64Data");

      debugPrint("📎 ${file.name}");
      debugPrint("📎 Binary: ${(bytes.length / 1024).toStringAsFixed(1)} KB");
      debugPrint(
        "📎 Base64: ${(base64Data.length / 1024).toStringAsFixed(1)} KB",
      );

      fileList.add({
        "type": "1",
        "FileBytes": base64Data,
        "filename": file.name,
      });
    }

    debugPrint("📎 Total files: ${fileList.length}");

    return fileList;
  }

  static Future<ContactUsResponse> submitContactForm(
    ContactUsRequest request,
  ) async {
    try {
      debugPrint('═══════════════════════════════════════════');
      debugPrint('📬 CONTACT US SUBMISSION - START');
      debugPrint('═══════════════════════════════════════════');

      final data = json.encode(request.toJson());

      // debugPrint('🌐 URL: $_contactApiUrl');
      debugPrint('Contact us submission started');
      final response = await ApiClient.request(
        url: Urls.contactUs,
        type: ApiType.wallet,
        method: 'POST',
        data: data,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'User-Agent': 'PostmanRuntime/7.37.3',
            'Connection': 'keep-alive',
            'Accept-Encoding': 'gzip, deflate, br',
          },
        ),
      );

      debugPrint('✅ RESPONSE:');
      debugPrint('   Status: ${response.statusCode}');
      debugPrint('   Data: ${response.data}');
      debugPrint('═══════════════════════════════════════════');

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.data is Map) {
          return ContactUsResponse.fromJson(
            Map<String, dynamic>.from(response.data),
          );
        }
        if (response.data is String) {
          try {
            final parsed = jsonDecode(response.data);
            if (parsed is Map) {
              return ContactUsResponse.fromJson(
                Map<String, dynamic>.from(parsed),
              );
            }
          } catch (_) {}
        }
        return const ContactUsResponse(success: true, message: 'sent');
      }

      return ContactUsResponse.failure('status_${response.statusCode}');
    } on DioException catch (e) {
      debugPrint('❌ DIO: ${e.type} | ${e.message}');
      debugPrint('   Status: ${e.response?.statusCode}');
      debugPrint('   Data: ${e.response?.data}');

      String errorMsg;
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
          errorMsg = 'connection_timeout';
          break;
        case DioExceptionType.sendTimeout:
          errorMsg = 'send_timeout';
          break;
        case DioExceptionType.receiveTimeout:
          errorMsg = 'receive_timeout';
          break;
        case DioExceptionType.connectionError:
          errorMsg = 'connection_error';
          break;
        default:
          final msg = e.response?.data is Map
              ? '${e.response?.data?['Message'] ?? ''}'
              : '';
          errorMsg = msg.isNotEmpty ? msg : 'connection_error';
      }

      return ContactUsResponse.failure(errorMsg);
    } catch (e, stackTrace) {
      debugPrint('❌ ERROR: $e');
      debugPrint('   Stack: $stackTrace');
      return ContactUsResponse.failure('unexpected_error');
    }
  }

  // ── Complaint Types (Report To Us) ──
  static Future<List<ComplaintTypeModel>> getComplaintTypes_reportToUs() async {
    try {
      debugPrint('📋 [getComplaintTypes_reportToUs] Fetching...');

      debugPrint(
        '🔑 [getComplaintTypes_reportToUs] JWT will be attached by ApiClient',
      );

      final response = await ApiClient.request(
        url: Urls.complaintTypeReportToUs,
        type: ApiType.wallet,
        method: 'GET',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/xml',
            'User-Agent': 'PostmanRuntime/7.37.3',
            'Connection': 'keep-alive',
            'Accept-Encoding': 'gzip, deflate, br',
          },
          responseType: ResponseType.plain,
        ),
      );

      debugPrint(
        '✅ [getComplaintTypes_reportToUs] Status: ${response.statusCode}',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        if (data is String && data.trimLeft().startsWith('<')) {
          final types = ComplaintTypeModel.parseXmlResponse(data);
          debugPrint(
            '✅ [getComplaintTypes_reportToUs] Parsed ${types.length} types',
          );
          return types;
        }
      }

      debugPrint(
        '⚠️ [getComplaintTypes_reportToUs] Unexpected: ${response.statusCode}',
      );
      return [];
    } on DioException catch (e) {
      debugPrint(
        '❌ [getComplaintTypes_reportToUs] DIO: ${e.type} | ${e.message}',
      );
      debugPrint('   Status: ${e.response?.statusCode}');
      debugPrint('   Data: ${e.response?.data}');
      return [];
    } catch (e) {
      debugPrint('❌ [getComplaintTypes_reportToUs] error: $e');
      return [];
    }
  }

  static Future<Map<String, String>> changePassword({
    required String accId,
    required String oldPassword,
    required String newPassword,
    required String language,
    required bool isCustomer,
  }) async {
    try {
      final typeId = isCustomer ? '0' : '1';

      debugPrint('🔑 changePassword API call:');
      debugPrint('   AccId: ${normalizeEncrypted(accId)}');
      debugPrint('   typeId: $typeId');

      final response = await ApiClient.request(
        url: Urls.passwordChange,
        type: ApiType.main,
        method: 'POST',
        data: {
          'AccId': normalizeEncrypted(accId),
          'oldPassword': oldPassword,
          'newPassword': newPassword,
          'typeId': typeId,
        },
        query: {'lang': language},
      );

      final raw = response.data;
      debugPrint('🔑 changePassword raw response: $raw');

      if (raw == null) {
        return {
          'success': 'false',
          'message': language == 'ar'
              ? 'لم يتم استلام رد من الخادم'
              : 'No response received from server',
        };
      }

      // ── Parse JSON response ──
      Map<String, dynamic> jsonResult;

      if (raw is List && raw.isNotEmpty) {
        // Response is a JSON array like [{"Status":"...","Message":"..."}]
        jsonResult = Map<String, dynamic>.from(raw.first);
      } else if (raw is Map) {
        jsonResult = Map<String, dynamic>.from(raw);
      } else if (raw is String) {
        // Try parsing string as JSON
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List && decoded.isNotEmpty) {
            jsonResult = Map<String, dynamic>.from(decoded.first);
          } else if (decoded is Map) {
            jsonResult = Map<String, dynamic>.from(decoded);
          } else {
            return {
              'success': 'false',
              'message': language == 'ar'
                  ? 'رد غير صالح من الخادم'
                  : 'Invalid response from server',
            };
          }
        } catch (_) {
          return {
            'success': 'false',
            'message': language == 'ar'
                ? 'رد غير صالح من الخادم'
                : 'Invalid response from server',
          };
        }
      } else {
        return {
          'success': 'false',
          'message': language == 'ar'
              ? 'رد غير صالح من الخادم'
              : 'Invalid response from server',
        };
      }

      final status = jsonResult['Status']?.toString() ?? '';
      final message = jsonResult['Message']?.toString() ?? '';

      debugPrint('🔑 changePassword parsed: status=$status, message=$message');

      if (status == 'Success') {
        return {
          'success': 'true',
          'message': _localizePasswordMessage(message, language),
        };
      } else {
        return {
          'success': 'false',
          'message': _localizePasswordMessage(message, language),
        };
      }
    } on DioException catch (e) {
      debugPrint(
        '❌ changePassword DioException: ${e.response?.statusCode} - ${e.response?.data}',
      );
      final statusCode = e.response?.statusCode ?? 0;
      String message;
      String messageAr;

      switch (statusCode) {
        case 400:
          message = 'Invalid request. Please check your input.';
          messageAr = 'طلب غير صالح. يرجى التحقق من المدخلات.';
          break;
        case 401:
          message = 'Session expired. Please login again.';
          messageAr = 'انتهت الجلسة. يرجى تسجيل الدخول مرة أخرى.';
          break;
        case 404:
          message = 'Account not found.';
          messageAr = 'الحساب غير موجود.';
          break;
        case 500:
          message = 'Server error. Please try again later.';
          messageAr = 'خطأ في الخادم. يرجى المحاولة لاحقاً.';
          break;
        default:
          message = 'Connection error. Please try again.';
          messageAr = 'خطأ في الاتصال. يرجى المحاولة مرة أخرى.';
      }

      return {
        'success': 'false',
        'message': language == 'ar' ? messageAr : message,
      };
    } catch (e, stackTrace) {
      debugPrint('❌ changePassword error: $e');
      debugPrint('   stackTrace: $stackTrace');
      return {
        'success': 'false',
        'message': language == 'ar'
            ? 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.'
            : 'An unexpected error occurred. Please try again.',
      };
    }
  }

  static Future<Map<String, dynamic>> getProfileDetailsApi(
    String customerId,
    String customerType,
  ) async {
    return _trackApiCall('getProfileDetailsApi', () async {
      try {
        final url = '${Urls.profileDetails}/$customerId/$customerType';
        debugPrint('📤 GetProfile: $url');

        final response = await ApiClient.request(
          url: url,
          type: ApiType.smartfujairah,
          method: "GET",
          data: {},
        );

        debugPrint('📥 GetProfile Status: ${response.statusCode}');
        debugPrint('📥 GetProfile Response: ${response.data}');

        if (response.statusCode != 200) {
          return {
            "success": false,
            "message": "HTTP ${response.statusCode}: Failed to load profile",
          };
        }

        var data = response.data;

        if (data == null) {
          return {"success": false, "message": "No profile data found"};
        }

        if (data is String && data.startsWith("<")) {
          return {
            "success": false,
            "message": "Server returned HTML error (invalid route)",
          };
        }

        // ✅ If data is a String, decode it to Map first
        if (data is String) {
          data = jsonDecode(data);
        }

        // ✅ Parse based on customerType
        if (customerType == 'Customer') {
          return {"success": true, "data": ProfileDetails.fromJson(data)};
        } else {
          return {
            "success": true,
            "data": CompanyProfileDetails.fromJson(data),
          };
        }
      } catch (e) {
        debugPrint('❌ GetProfile error: $e');
        return {"success": false, "message": "Error: ${e.toString()}"};
      }
    });
  }

  static Future<List<dynamic>> getCountries() async {
    try {
      final response = await ApiClient.request(
        url: Urls.getCRMCountries,
        type: ApiType.wallet,
        method: "POST",
        data: {},
      );
      if (response.statusCode == 200) {
        var data = response.data;
        if (data is String) data = jsonDecode(data);
        if (data is List) {
          debugPrint('📥 Countries: ${data.length} items');
          return data;
        }
      }
      return [];
    } catch (e) {
      debugPrint('❌ GetCountries error: $e');
      return [];
    }
  }

  static Future<List<dynamic>> getLocations() async {
    try {
      final response = await ApiClient.request(
        url: Urls.getLocations,
        type: ApiType.wallet,
        method: "GET",
        data: {},
      );
      if (response.statusCode == 200) {
        var data = response.data;
        if (data is String) data = jsonDecode(data);
        if (data is List) {
          debugPrint('📥 Locations: ${data.length} items');
          return data;
        }
      }
      return [];
    } catch (e) {
      debugPrint('❌ GetLocations error: $e');
      return [];
    }
  }

  static Future<List<dynamic>> getEmirates() async {
    try {
      final response = await ApiClient.request(
        url: Urls.getEmirates,
        type: ApiType.wallet,
        method: "GET",
        data: {},
      );
      if (response.statusCode == 200) {
        var data = response.data;
        if (data is String) data = jsonDecode(data);
        if (data is List) {
          debugPrint('📥 Emirates: ${data.length} items');
          return data;
        }
      }
      return [];
    } catch (e) {
      debugPrint('❌ GetEmirates error: $e');
      return [];
    }
  }

  static Future<List<dynamic>> getEmirateCities() async {
    try {
      final response = await ApiClient.request(
        url: Urls.getEmirateCities,
        type: ApiType.wallet,
        method: "GET",
        data: {},
      );
      if (response.statusCode == 200) {
        var data = response.data;
        if (data is String) data = jsonDecode(data);
        if (data is List) {
          debugPrint('📥 Cities: ${data.length} items');
          return data;
        }
      }
      return [];
    } catch (e) {
      debugPrint('❌ GetEmirateCities error: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>> updateCustomer(
    Map<String, dynamic> data,
  ) async {
    try {
      debugPrint('📤 REQUEST BODY: ${jsonEncode(data)}');
      final response = await ApiClient.request(
        //  url: "https://portal.fujmun.gov.ae/walletwstest/api/smartfujairah/UpdateCustomer",
        url: Urls.updateCustomer,
        type: ApiType.smartfujairah,
        method: "POST",
        data: data,
      );

      debugPrint('📥 STATUS: ${response.statusCode}');
      debugPrint('📥 RESPONSE: ${response.data}');

      if (response.statusCode != 200) {
        return {
          "success": false,
          "message": "Failed to update profile (${response.statusCode})",
        };
      }

      var responseData = response.data;

      if (responseData is String) {
        try {
          responseData = jsonDecode(responseData);
        } catch (_) {}
      }

      if (responseData is String && responseData.startsWith("<")) {
        return {"success": false, "message": "Server returned HTML error"};
      }

      return {
        "success": true,
        "message": responseData is Map
            ? responseData['message'] ?? "Profile updated successfully"
            : "Profile updated successfully",
        "data": responseData,
      };
    } catch (e) {
      debugPrint('❌ UpdateCustomer error: $e');

      return {"success": false, "message": "Error: ${e.toString()}"};
    }
  }

  static Future<Map<String, dynamic>> updateCompany(
    Map<String, dynamic> data,
  ) async {
    try {
      debugPrint('📤 REQUEST BODY: ${jsonEncode(data)}');
      final response = await ApiClient.request(
        // url:
        //      "https://portal.fujmun.gov.ae/walletwstest/api/smartfujairah/UpdateCustomer",
        url: Urls.updateCompany,
        type: ApiType.smartfujairah,
        method: "POST",
        data: data,
      );

      debugPrint('📥 STATUS: ${response.statusCode}');
      debugPrint('📥 RESPONSE: ${response.data}');

      if (response.statusCode != 200) {
        return {
          "success": false,
          "message": "Failed to update profile (${response.statusCode})",
        };
      }

      var responseData = response.data;

      if (responseData is String) {
        try {
          responseData = jsonDecode(responseData);
        } catch (_) {}
      }

      if (responseData is String && responseData.startsWith("<")) {
        return {"success": false, "message": "Server returned HTML error"};
      }

      return {
        "success": true,
        "message": responseData is Map
            ? responseData['message'] ?? "Profile updated successfully"
            : "Profile updated successfully",
        "data": responseData,
      };
    } catch (e) {
      debugPrint('❌ UpdateCustomer error: $e');

      return {"success": false, "message": "Error: ${e.toString()}"};
    }
  }

  static Future<Map<String, dynamic>> getInvoiceByRefNo(
    String refNo,
    String lang,
  ) async {
    return _trackApiCall('getInvoiceByRefNo', () async {
      try {
        final response = await ApiClient.request(
          url: '${Urls.getQuickPayDetailsByRef}/$refNo/$lang',
          type: ApiType.wallet,
          method: "GET",
        );

        debugPrint('Invoice Search Status: ${response.statusCode}');

        if (response.statusCode != 200) {
          return {
            "success": false,
            "message": "Failed to fetch invoice (${response.statusCode})",
          };
        }

        var responseData = response.data;
        if (responseData is String) responseData = jsonDecode(responseData);

        if (responseData is List && responseData.isNotEmpty) {
          return {"success": true, "data": responseData};
        }

        return {"success": false, "message": "No invoice found"};
      } catch (e) {
        debugPrint('❌ getInvoiceByRefNo error: $e');
        return {"success": false, "message": "Error: ${e.toString()}"};
      }
    });
  }

  static Future<Map<String, dynamic>> completePayment(
    Map<String, dynamic> data,
  ) async {
    const maxRetries = 3;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        debugPrint('📤 CompletePayment attempt $attempt/$maxRetries');

        final response = await ApiClient.request(
          url: Urls.completePayment,
          type: ApiType.wallet,
          method: "POST",
          data: jsonEncode(data),
        );

        debugPrint('CompletePayment Status: ${response.statusCode}');

        if (response.statusCode == 404 && attempt < maxRetries) {
          debugPrint('⚠️ Got 404, retrying in ${attempt * 2}s...');
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }

        if (response.statusCode != 200) {
          return {
            "success": false,
            "message": "Failed to complete payment (${response.statusCode})",
          };
        }

        final responseData = response.data;

        // ✅ Handle String response ("SUCCESS")
        if (responseData is String) {
          final cleaned = responseData.replaceAll('"', '').trim().toUpperCase();
          if (cleaned == 'SUCCESS') {
            return {
              "success": true,
              "message": "Payment completed successfully",
            };
          }
          // Try parsing as JSON map
          try {
            final parsed = jsonDecode(responseData);
            if (parsed is Map<String, dynamic>) {
              return {
                "success": true,
                "message":
                    parsed['message'] ?? "Payment completed successfully",
                "data": parsed,
              };
            }
          } catch (_) {}
          // Unknown string
          return {"success": true, "message": responseData};
        }

        // ✅ Handle Map response
        if (responseData is Map<String, dynamic>) {
          return {
            "success": true,
            "message":
                responseData['message'] ?? "Payment completed successfully",
            "data": responseData,
          };
        }

        // ✅ Fallback
        return {"success": true, "message": "Payment completed successfully"};
      } catch (e) {
        debugPrint('❌ completePayment error (attempt $attempt): $e');
        if (attempt < maxRetries) {
          await Future.delayed(Duration(seconds: attempt * 2));
          continue;
        }
        return {"success": false, "message": "Error: ${e.toString()}"};
      }
    }

    return {"success": false, "message": "Failed after $maxRetries attempts"};
  }

  static Future<List<CrmFileModel>> getCrmFiles({
    required String customerId,
    required String customerType,
  }) async {
    return _trackApiCall('getCrmFiles', () async {
      try {
        final url = '${Urls.getCRMFiles}/$customerId/$customerType';

        debugPrint("📥 getCrmFiles URL: $url");

        final response = await ApiClient.request(
          url: url,
          type: ApiType.smartfujairah,
          method: "GET",
        );

        debugPrint("📡 getCrmFiles Status: ${response.statusCode}");

        if (response.statusCode == 200) {
          final List data = response.data is String
              ? jsonDecode(response.data)
              : response.data;
          return data
              .map((e) => CrmFileModel.fromJson(e as Map<String, dynamic>))
              .toList();
        } else {
          throw Exception('Failed to load files: ${response.statusCode}');
        }
      } catch (e) {
        debugPrint("❌ getCrmFiles error: $e");
        rethrow;
      }
    });
  }

  static Future<bool> deleteCrmFile({
    required int fileId,
    required String customerType,
  }) async {
    return _trackApiCall('deleteCrmFile', () async {
      try {
        final url = '${Urls.deleteCrmFile}/$fileId/$customerType';

        debugPrint("📥 deleteCrmFile URL: $url");

        final response = await ApiClient.request(
          url: url,
          type: ApiType.smartfujairah,
          method: "POST",
        );

        debugPrint("📡 deleteCrmFile Status: ${response.statusCode}");
        debugPrint("📡 deleteCrmFile Response: ${response.data}");

        if (response.statusCode == 200) {
          final data = response.data is String
              ? response.data
              : response.data.toString();
          return data.toString().toLowerCase().contains('success');
        }
        return false;
      } catch (e) {
        debugPrint("❌ deleteCrmFile error: $e");
        return false;
      }
    });
  }

  static Future<Map<String, dynamic>> uploadCrmFile({
    required String customerId,
    required String customerType,
    required String fileType,
    required Uint8List fileBytes,
    required String fileName,
  }) async {
    try {
      const url = Urls.uploadCRMFiles;

      debugPrint("uploadCrmFile start");

      final formData = FormData.fromMap({
        'customerID': customerId,
        'fileType': fileType,
        'customerType': customerType,
        'File': MultipartFile.fromBytes(fileBytes, filename: fileName),
      });
      // final formData = FormData.fromMap({
      //   'files': [MultipartFile.fromBytes(fileBytes, filename: fileName)],
      //   'customerID': customerId,
      //   'fileType': fileType,
      //   'customerType': customerType,
      // });

      final response = await ApiClient.request(
        url: url,
        type: ApiType.smartfujairah,
        method: "POST",
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      debugPrint("📡 uploadCrmFile Status: ${response.statusCode}");
      debugPrint("📡 uploadCrmFile Response: ${response.data}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {"success": true, "message": "File uploaded successfully"};
      }
      return {
        "success": false,
        "message": "Upload failed (${response.statusCode})",
      };
    } catch (e) {
      debugPrint("❌ uploadCrmFile error: $e");
      return {"success": false, "message": "Error: ${e.toString()}"};
    }
  }

  static Future<Uint8List?> downloadCrmFile(String filePath) async {
    try {
      final fullUrl = '${Urls.crmfileDownloader}?fileName=$filePath';

      debugPrint("📥 downloadCrmFile URL: $fullUrl");

      final response = await ApiClient.request(
        url: fullUrl,
        type: ApiType.smartfujairah,
        method: 'GET',
        options: Options(responseType: ResponseType.bytes),
      );

      debugPrint("📡 downloadCrmFile Status: ${response.statusCode}");

      if (response.statusCode == 200 && response.data != null) {
        return Uint8List.fromList(response.data);
      }
      debugPrint("❌ downloadCrmFile failed: ${response.statusCode}");
      return null;
    } catch (e) {
      debugPrint("❌ downloadCrmFile error: $e");
      return null;
    }
  }

  // ── Payment List ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getPaymentList({
    required String userId,
    required String customerType,
    required String languageCode,
  }) async {
    return _trackApiCall('getPaymentList', () async {
      try {
        final lang = languageCode == 'en' ? 'en' : 'ar';
        final urll = '${Urls.paymentList}/$userId/$customerType/$lang';

        debugPrint("Dio Request URL: $urll");

        final response = await ApiClient.request(
          url: urll,
          type: ApiType.smartfujairah,
          method: "GET",
        );

        debugPrint("Dio Response code: ${response.statusCode}");

        if (response.statusCode == 200) {
          final data = response.data is String
              ? jsonDecode(response.data)
              : response.data;
          return Map<String, dynamic>.from(data);
        } else {
          throw Exception(
            'Failed to load payments, Status code: ${response.statusCode}',
          );
        }
      } catch (e) {
        debugPrint("Dio Error fetching payments: $e");
        rethrow;
      }
    });
  }

  static Future<Map<String, dynamic>?> getGeneralForm(String serviceId) async {
    try {
      final response = await ApiClient.request(
        url: '${Urls.getGeneralForm}/$serviceId',
        type: ApiType.smartfujairah,
        method: 'GET',
      );

      final raw = response.data;

      debugPrint('📋 GeneralForm status: ${response.statusCode}');
      debugPrint('📋 GeneralForm response: $raw');

      if (response.statusCode != 200 || raw == null) {
        return null;
      }

      if (raw is Map<String, dynamic>) {
        return raw;
      }

      if (raw is String) {
        final content = raw.trim();

        // Avoid decoding HTML error pages.
        if (content.startsWith('<')) {
          debugPrint('❌ GeneralForm returned HTML instead of JSON');
          return null;
        }

        final decoded = jsonDecode(content);

        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }

      debugPrint('❌ Unexpected GeneralForm response format');
      return null;
    } catch (e, stackTrace) {
      debugPrint('❌ GeneralForm API error: $e');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>?> getLandCriteria() async {
    try {
      final response = await ApiClient.request(
        url: Urls.getLandCriteria,
        type: ApiType.smartfujairah,
        method: 'GET',
      );

      final raw = response.data;
      if (raw == null) return null;

      final dynamic decoded = raw is String ? jsonDecode(raw) : raw;

      if (decoded is! List) {
        debugPrint(
          'getLandCriteria: expected a JSON array, '
          'received ${decoded.runtimeType}',
        );
        return null;
      }

      final criteria = decoded.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid land criteria item');
        }

        return Map<String, dynamic>.from(item);
      }).toList();

      debugPrint(
        'getLandCriteria: loaded '
        '${criteria.length} options',
      );

      return criteria;
    } catch (error) {
      debugPrint('getLandCriteria error: $error');
      return null;
    }
  }

  // ══════════════════════════════════════════════════════════════
  // FORGOT PASSWORD APIs (matching existing web app endpoints)
  // ══════════════════════════════════════════════════════════════

  static Future<Map<String, dynamic>> getUserNumber({
    required String username,
    required String customerType,
  }) async {
    try {
      final cleanUsername = username.trim();
      final cleanType = customerType.trim();

      if (cleanUsername.isEmpty || cleanType.isEmpty) {
        return {
          'success': false,
          'message': 'Username and customer type are required',
        };
      }

      final encryptedUsername = await encryptCustomerId(cleanUsername);

      final response = await ApiClient.request(
        url: Urls.getUserNumber,
        type: ApiType.main,
        method: 'GET',
        query: {'userName': encryptedUsername, 'type': cleanType},
      );

      debugPrint('GetUserNumber status: ${response.statusCode}');

      if (response.statusCode != 200) {
        return {
          'success': false,
          'message': 'Failed to retrieve user details (${response.statusCode})',
        };
      }

      final parsed = _parseApiResponse(response.data);

      if (parsed == null) {
        return {'success': false, 'message': 'Invalid server response'};
      }

      final status = parsed['Status']?.toString().toLowerCase();

      final result = parsed['result']?.toString();

      final success = status == 'success' && (result == null || result == '1');

      if (!success) {
        return {
          'success': false,
          'message': parsed['text']?.toString().trim().isNotEmpty == true
              ? parsed['text'].toString()
              : 'Unable to find the registered mobile number',
        };
      }

      return {
        'success': true,
        'mobile': parsed['data']?.toString() ?? '',
        'message': parsed['text']?.toString() ?? '',
      };
    } catch (error, stack) {
      debugPrint('GetUserNumber exception: ${error.runtimeType}');
      debugPrintStack(stackTrace: stack);

      return {'success': false, 'message': 'Unable to retrieve user details'};
    }
  }

  /// Extracts JSON from API response which can be:
  /// 1. XML-wrapped: <?xml ...><string xmlns="...">{"Status":"Success",...}</string>
  /// 2. Plain JSON string: {"Status":"Success",...}
  /// 3. Already a Map
  static Map<String, dynamic>? _parseApiResponse(dynamic responseData) {
    if (responseData is Map) {
      return Map<String, dynamic>.from(responseData);
    }

    if (responseData is String) {
      var jsonString = responseData.trim();

      final xmlRegex = RegExp(r'<string[^>]*>(.*?)</string>', dotAll: true);

      final match = xmlRegex.firstMatch(jsonString);

      if (match != null) {
        jsonString = match.group(1)?.trim() ?? '';
      }

      try {
        final parsed = jsonDecode(jsonString);

        if (parsed is Map) {
          return Map<String, dynamic>.from(parsed);
        }
      } catch (e) {
        debugPrint('❌ JSON parse error: $e');
      }
    }

    return null;
  }

  static const String _forgotUsernameKey = 'FORGOT_USERNAME';

  static bool _isForgotUsernameRequest(String username) {
    return username.trim().toUpperCase() == _forgotUsernameKey;
  }

  static Future<Map<String, dynamic>> generatePinCode({
    required String mobileNumber,
    required String customerType,
    required String username,
  }) async {
    return _trackApiCall('generatePinCode', () async {
      try {
        final mobile = mobileNumber.trim();
        final type = customerType.trim();
        final normalizedUsername = username.trim();
        debugPrint(
          '📤 GeneratePinCode: mobile=$mobile, type=$type, username=$username',
        );
        if (mobile.isEmpty) {
          return {
            'success': false,
            'message': 'Mobile number is required',
            'otp': null,
          };
        }

        if (type.isEmpty) {
          return {
            'success': false,
            'message': 'Customer type is required',
            'otp': null,
          };
        }

        if (normalizedUsername.isEmpty) {
          return {
            'success': false,
            'message': 'Username is required',
            'otp': null,
          };
        }

        final isForgotUsername = _isForgotUsernameRequest(normalizedUsername);

        final requestUsername = await encryptCustomerId(normalizedUsername);

        final response = await ApiClient.request(
          url: Urls.generatePinCode,
          type: ApiType.main,
          method: 'GET',
          query: {
            'mobileNumber': mobile,
            'type': type,
            'userName': requestUsername,
          },
        );

        if (response.statusCode != 200) {
          return {
            'success': false,
            'message': 'Failed to generate PIN (${response.statusCode})',
            'otp': null,
          };
        }

        final parsed = _parseApiResponse(response.data);

        if (parsed == null) {
          return {
            'success': false,
            'message': 'Invalid response format',
            'otp': null,
          };
        }

        final status = parsed['Status']?.toString().toLowerCase();

        final resultValue = parsed['result'];

        final success =
            status == 'success' &&
            (resultValue == 1 || resultValue?.toString() == '1');

        String? otp;

        // Return OTP only for the forgot-username flow.
        if (success && isForgotUsername) {
          final otpValue =
              parsed['otp'] ??
              parsed['OTP'] ??
              parsed['pinCode'] ??
              parsed['PinCode'] ??
              parsed['data'];

          final parsedOtp = otpValue?.toString().trim();

          if (parsedOtp != null &&
              parsedOtp.isNotEmpty &&
              parsedOtp.toLowerCase() != 'null') {
            otp = parsedOtp;
          }
        }

        debugPrint(
          '🔐 GeneratePinCode: '
          'success=$success, '
          'forgotUsername=$isForgotUsername, '
          'otpReceived=${otp != null}',
        );

        return {
          'success': success,
          'message':
              parsed['text']?.toString() ??
              parsed['message']?.toString() ??
              parsed['Message']?.toString() ??
              (success
                  ? 'PIN code sent successfully'
                  : 'Mobile number not found'),
          'otp': otp,
        };
      } catch (e, stackTrace) {
        debugPrint('❌ generatePinCode error: $e');
        debugPrintStack(stackTrace: stackTrace);

        return {
          'success': false,
          'message': 'Unable to generate PIN code',
          'otp': null,
        };
      }
    });
  }

  // ── verifyPinCode ──
  static Future<Map<String, dynamic>> verifyPinCode({
    required String pinCode,
    required String customerType,
    required String username,
  }) async {
    try {
      final cleanPin = pinCode.trim();
      final cleanUsername = username.trim();

      if (cleanPin.isEmpty ||
          cleanUsername.isEmpty ||
          customerType.trim().isEmpty) {
        return {'success': false, 'message': 'Missing verification details'};
      }

      final encryptedUsername = await encryptCustomerId(cleanUsername);

      // Do not log username, PIN, or encrypted credentials.
      debugPrint(
        'VerifyPinCode request started: '
        'type=$customerType, pinLength=${cleanPin.length}',
      );

      final response = await ApiClient.request(
        url: Urls.verifyPinCode,
        type: ApiType.main,
        method: 'GET',
        query: {
          'pinCode': cleanPin,
          'type': customerType.trim(),
          'userName': encryptedUsername,
        },
      );

      debugPrint('VerifyPinCode status: ${response.statusCode}');

      if (response.statusCode != 200) {
        return {
          'success': false,
          'message': 'Failed to verify PIN (${response.statusCode})',
        };
      }

      final parsed = _parseApiResponse(response.data);

      if (parsed == null) {
        return {'success': false, 'message': 'Invalid response format'};
      }

      final status = parsed['Status']?.toString().toLowerCase();

      final result = parsed['result']?.toString();

      final success = status == 'success' && (result == null || result == '1');

      if (success) {
        return {
          'success': true,
          'message': parsed['text']?.toString() ?? 'PIN verified',
        };
      }

      // Do not expose backend stack traces to the user.
      final serverText = parsed['text']?.toString().trim();

      return {
        'success': false,
        'message': serverText?.isNotEmpty == true
            ? serverText
            : 'Unable to verify PIN. Please try again.',
      };
    } catch (error, stack) {
      debugPrint(
        'VerifyPinCode exception: '
        '${error.runtimeType}',
      );
      debugPrintStack(stackTrace: stack);

      return {
        'success': false,
        'message': 'Unable to verify PIN. Please try again.',
      };
    }
  }

  static Future<Map<String, dynamic>?> submitGeneralForm({
    required String serviceId,
    required String userId,
    required String customerType,
    required int branch,
    required List<Map<String, dynamic>> fieldValues,
    // required List<Map<String, dynamic>> requiredFiles,
  }) async {
    final payload = <String, dynamic>{
      'ServiceId': int.tryParse(serviceId) ?? 0,
      'CustomerID': int.tryParse(userId) ?? 0,
      'CustomerType': customerType,
      'Branch': branch,
      'FieldValues': fieldValues,
      //   'RequiredFiles': requiredFiles,
    };

    try {
      // Do not print Base64 file content.
      final payloadSize = utf8.encode(jsonEncode(payload)).length;

      debugPrint('InsertSubmission payload:');
      debugPrint(' payload: $payload');
      debugPrint('   ServiceId: $serviceId');
      debugPrint('   ServiceId: $serviceId');
      debugPrint('   CustomerType: $customerType');
      debugPrint('   Branch: $branch');
      debugPrint('   Fields: ${fieldValues.length}');
      //  debugPrint('   Files: ${requiredFiles.length}');
      debugPrint(
        '   Payload size: '
        '${(payloadSize / 1024 / 1024).toStringAsFixed(2)} MB',
      );

      final response = await ApiClient.request(
        url: Urls.insertSubmission,
        type: ApiType.smartfujairah,
        method: 'POST',
        data: payload,
      );

      debugPrint('📋 InsertSubmission status: ${response.statusCode}');
      debugPrint('📋 InsertSubmission response: ${response.data}');

      final parsed = _parseSubmissionResponse(response.data);

      // The API may return a reference number without a Success field.
      if (parsed != null &&
          parsed['Success'] == null &&
          parsed['success'] == null) {
        final referenceNumber =
            parsed['ReferenceNumber'] ??
            parsed['referenceNumber'] ??
            parsed['refNumber'];

        if (referenceNumber != null &&
            referenceNumber.toString().trim().isNotEmpty) {
          parsed['Success'] = true;
        }
      }

      return parsed;
    } on DioException catch (e, stackTrace) {
      debugPrint('❌ InsertSubmission Dio error');
      debugPrint('   Type: ${e.type}');
      debugPrint('   Message: ${e.message}');
      debugPrint('   Error: ${e.error}');
      debugPrint('   Status: ${e.response?.statusCode}');
      debugPrint('   Response: ${e.response?.data}');
      debugPrintStack(stackTrace: stackTrace);

      if (e.error is HandshakeException) {
        throw Exception(
          'Secure connection to the server failed. '
          'Please try again or contact support.',
        );
      }

      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('The request timed out. Please try again.');
      }

      if (e.response?.statusCode == 413) {
        throw Exception('The uploaded files are too large.');
      }

      final serverMessage = _extractSubmissionMessage(e.response?.data);

      throw Exception(serverMessage ?? 'Unable to submit the application.');
    } catch (e, stackTrace) {
      debugPrint('❌ InsertSubmission error: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Map<String, dynamic>? _parseSubmissionResponse(dynamic raw) {
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return Map<String, dynamic>.from(raw.first as Map);
    }

    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);

        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }

        if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
          return Map<String, dynamic>.from(decoded.first as Map);
        }
      } catch (e) {
        debugPrint('❌ Invalid submission response: $e');
      }
    }

    return null;
  }

  static Future<Map<String, dynamic>> updatePassword({
    required String username,
    required String customerType,
    required String newPassword,
  }) async {
    return _trackApiCall('updatePassword', () async {
      final cleanUsername = username.trim();
      final cleanType = customerType.trim();

      if (cleanUsername.isEmpty || cleanType.isEmpty || newPassword.isEmpty) {
        return {'success': false, 'message': 'Missing password update details'};
      }

      try {
        // Do not log username, password, or request URL.

        //   final encryptedUsername = _prepareOtpUsername(cleanUsername);
        final encryptedUsername = await encryptCustomerId(cleanUsername);
        debugPrint(encryptedUsername);
        debugPrint(
          'UpdatePassword started: '
          'type=$cleanType, '
          'passwordLength=${newPassword.length}'
          'encryptedUsername=${encryptedUsername?.length}',
        );

        final response = await ApiClient.request(
          url: Urls.updatePassword,
          type: ApiType.main,
          method: 'GET',
          query: {
            'userName': encryptedUsername,
            'type': cleanType,
            'newPassword': newPassword,
          },
          options: Options(responseType: ResponseType.plain),
        );

        debugPrint(
          'UpdatePassword status: '
          '${response.statusCode}',
        );

        if (response.statusCode != 200) {
          return {
            'success': false,
            'message': 'Unable to update password (${response.statusCode})',
          };
        }

        final parsed = _parseApiResponse(response.data);

        if (parsed == null) {
          return {
            'success': false,
            'message': 'Invalid password update response',
          };
        }

        final status = parsed['Status']?.toString().trim().toLowerCase();

        final result = parsed['result']?.toString().trim();

        final success =
            status == 'success' &&
            (result == null || result.isEmpty || result == '1');

        final serverMessage =
            parsed['text']?.toString().trim() ??
            parsed['Message']?.toString().trim();

        return {
          'success': success,
          'message': serverMessage?.isNotEmpty == true
              ? serverMessage
              : success
              ? 'Password updated successfully'
              : 'Password update failed',
        };
      } catch (error, stack) {
        debugPrint(
          'UpdatePassword exception: '
          '${error.runtimeType}',
        );
        debugPrintStack(stackTrace: stack);

        return {
          'success': false,
          'message': 'Unable to update password. Please try again.',
        };
      }
    });
  }

  static Future<List<String>> getUsernamesByMobile({
    required String mobile,
    required String customerType,
    required String language,
    required String prefix,
  }) async {
    return _trackApiCall('getUsernamesByMobile', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getUserNames,
          type: ApiType.smartfujairah,
          method: 'POST',
          data: {
            'mobile': mobile,
            'type': customerType,
            'Lang': language,
            'prefix': prefix,
          },
          options: Options(
            contentType: Headers.jsonContentType,
            responseType: ResponseType.plain,
          ),
        );

        if (response.statusCode != 200) {
          throw Exception(
            'Failed to retrieve usernames: '
            '${response.statusCode}',
          );
        }

        dynamic raw = response.data;

        if (raw is String) {
          var text = raw.trim();

          if (text.startsWith('<')) {
            final document = xml.XmlDocument.parse(text);
            final nodes = document.findAllElements('string').toList();

            if (nodes.isEmpty) return [];

            text = nodes.first.text.trim();
          }

          if (text.isEmpty || text == 'null') return [];

          raw = jsonDecode(text);
        }

        if (raw is! List) return [];

        return raw
            .map((item) => item?.toString().trim() ?? '')
            .where((username) => username.isNotEmpty)
            .toSet()
            .toList();
      } catch (e) {
        debugPrint('❌ GetUsernamesByMobile error: $e');
        rethrow;
      }
    });
  }

  static Future<Map<String, dynamic>> addMoreFiles({
    required String requestRefNo,
    required List<Uint8List> filesBytes,
    required List<String> fileNames,
    required String customerFiles,
  }) async {
    return _trackApiCall('addMoreFiles', () async {
      try {
        final customerFilesValue = customerFiles.trim().toLowerCase();

        if (requestRefNo.trim().isEmpty) {
          return {
            'success': false,
            'message': 'Request reference number is required',
          };
        }

        if (filesBytes.isEmpty) {
          return {
            'success': false,
            'message': 'Please select at least one file',
          };
        }

        if (filesBytes.length != fileNames.length) {
          return {
            'success': false,
            'message': 'Files and file names do not match',
          };
        }

        if (customerFilesValue != 'true' && customerFilesValue != 'false') {
          return {
            'success': false,
            'message': 'customerFiles must be true or false',
          };
        }

        final files = List<MultipartFile>.generate(
          filesBytes.length,
          (index) => MultipartFile.fromBytes(
            filesBytes[index],
            filename: fileNames[index],
          ),
        );

        final formData = FormData.fromMap({
          'files': files,
          'RequestRefNo': requestRefNo.trim(),
          'CustomerFiles': customerFilesValue,
        });

        final response = await ApiClient.request(
          url: Urls.addMoreFiles,
          type: ApiType.smartfujairah,
          method: 'POST',
          data: formData,
          options: Options(
            contentType: Headers.multipartFormDataContentType,
            responseType: ResponseType.plain,
          ),
        );

        final message =
            response.data?.toString().replaceAll('"', '').trim() ?? '';

        final success =
            response.statusCode == 200 || response.statusCode == 201;

        return {
          'success': success,
          'message': message.isNotEmpty
              ? message
              : success
              ? 'Files Uploaded Successfully'
              : 'File upload failed',
          'data': response.data,
        };
      } catch (e) {
        debugPrint('❌ AddMoreFiles error: $e');

        return {'success': false, 'message': 'Unable to upload files'};
      }
    });
  }
  // Add these static methods inside your Apis class:

  static Future<List<dynamic>> getServiceCategories() async {
    return _trackApiCall('getServiceCategories', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getServiceCategoryList,
          type: ApiType.main,
          method: "GET",
        );

        debugPrint("📡 GetServiceCategory Status: ${response.statusCode}");

        if (response.statusCode == 200) {
          final data = response.data;
          if (data is String) {
            final parsed = _parseApiResponse(data);
            if (parsed != null && parsed['data'] != null) {
              return jsonDecode(parsed['data'].toString());
            }
            return jsonDecode(data);
          }
          if (data is List) return data;
          return [];
        }
        throw Exception('Failed to load categories: ${response.statusCode}');
      } catch (e) {
        debugPrint("❌ getServiceCategories error: $e");
        rethrow;
      }
    });
  }

  static Future<List<dynamic>> getServicesByCategoryId(int categoryId) async {
    return _trackApiCall('getServicesByCategoryId', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.getServicesByCategoryIdURL,
          type: ApiType.main,
          method: "GET",
          query: {'serviceCategoryId': categoryId.toString()},
        );

        debugPrint("📡 GetServicesByCategoryId Status: ${response.statusCode}");

        if (response.statusCode == 200) {
          final data = response.data;
          if (data is String) {
            final parsed = _parseApiResponse(data);
            if (parsed != null && parsed['data'] != null) {
              return jsonDecode(parsed['data'].toString());
            }
            return jsonDecode(data);
          }
          if (data is List) return data;
          return [];
        }
        throw Exception('Failed to load services: ${response.statusCode}');
      } catch (e) {
        debugPrint("❌ getServicesByCategoryId error: $e");
        rethrow;
      }
    });
  }

  static Future<Map<String, dynamic>> submitAppRating({
    required String deviceId,
    required String comments,
    required int ratingValue,
  }) async {
    return _trackApiCall('submitAppRating', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.rateAppURL,
          type: ApiType.main,
          method: "POST",
          query: {
            'deviceId': deviceId,
            'comments': comments,
            'ratingValue': ratingValue.toString(),
          },
        );

        debugPrint("📡 RateApp Status: ${response.statusCode}");
        debugPrint("📡 RateApp Response: ${response.data}");

        if (response.statusCode == 200) {
          return {"success": true, "message": "App rated successfully"};
        }
        return {
          "success": false,
          "message": "Failed to submit rating: ${response.statusCode}",
        };
      } catch (e) {
        debugPrint("❌ submitAppRating error: $e");
        return {"success": false, "message": "Error: ${e.toString()}"};
      }
    });
  }

  static Future<Map<String, dynamic>> submitServiceFeed({
    required int serviceId,
    required String comment,
    required int ratingValue,
  }) async {
    return _trackApiCall('submitServiceFeed', () async {
      try {
        final response = await ApiClient.request(
          url: Urls.createServiceFeedsURL,
          type: ApiType.main,
          method: "POST",
          query: {
            'serviceId': serviceId.toString(),
            'comment': comment,
            'ratingValue': ratingValue.toString(),
          },
        );

        debugPrint("📡 CreateServiceFeeds Status: ${response.statusCode}");
        debugPrint("📡 CreateServiceFeeds Response: ${response.data}");

        if (response.statusCode == 200) {
          return {"success": true, "message": "Service rated successfully"};
        }
        return {
          "success": false,
          "message": "Failed to submit rating: ${response.statusCode}",
        };
      } catch (e) {
        debugPrint("❌ submitServiceFeed error: $e");
        return {"success": false, "message": "Error: ${e.toString()}"};
      }
    });
  }

  /// Binds the current device to the logged-in user.
  /// Works automatically for both iOS (using KeyId) and Android (using DeviceId).

  static Future<void> bindDeviceAfterLogin({String? userId}) async {
    try {
      final jwtToken = await TokenService.fetchToken();
      if (jwtToken == null || jwtToken.isEmpty) {
        debugPrint(
          '⚠️ Device binding skipped: Unable to obtain an auth token.',
        );
        return;
      }

      await bindDeviceToUser(jwtToken, userId: userId);
    } catch (e) {
      debugPrint('⚠️ Device binding failed after login (non-fatal): $e');
    }
  }

  static Future<bool> bindDeviceToUser(
    String jwtToken, {
    String? userId,
  }) async {
    try {
      final isIos = Platform.isIOS;
      final isAndroid = Platform.isAndroid;

      if (!isIos && !isAndroid) {
        debugPrint('⚠️ Device binding skipped: Unsupported platform');
        return true;
      }

      final resolvedUserId = userId ?? (await UserPreferences.getUser())?.id;
      if (resolvedUserId == null || resolvedUserId.isEmpty) {
        debugPrint('⚠️ Device binding skipped: Unable to obtain User ID.');
        return true;
      }
      // 1. Fetch the correct identifier using your existing services
      final String? keyId = isIos
          ? await ClientAttestationService().getRegisteredKeyId()
          : null;

      final String? deviceId = isAndroid
          ? await DeviceIdService.getAppDeviceId()
          : null;

      // 2. Validate we have an identifier
      if ((isIos && (keyId == null || keyId.isEmpty)) ||
          (isAndroid && (deviceId == null || deviceId.isEmpty))) {
        debugPrint('ℹ️ No device identifier found. Skipping device binding.');
        return true;
      }

      debugPrint('🔗 Attempting to bind device to logged-in user...');

      // 3. Build the payload dynamically based on platform
      final Map<String, dynamic> payload = {
        'userId': resolvedUserId,
        'platform': isIos ? 'ios' : 'android',
        if (isIos) 'keyId': keyId,
        if (isAndroid) 'deviceId': deviceId,
      };

      // 4. Call the unified C# endpoint
      final response = await ApiClient.request(
        url: Urls.bindDevice, // e.g., "/api/AccountNew/client/bind-device"
        type: ApiType.main,
        method: "POST",
        data: payload,
        expectedFailureStatuses: const {409},
      );

      final responseData = response.data;

      if (response.statusCode == 200 &&
          responseData is Map &&
          responseData['success'] == true) {
        debugPrint('✅ Device bound to user successfully');
        return true;
      } else if (response.statusCode == 409) {
        debugPrint('⚠️ Device binding conflict (409).');
        return false;
      } else {
        debugPrint(
          '⚠️ Device binding rejected (status=${response.statusCode}).',
        );
        return true;
      }
    } catch (e) {
      // Network failures remain non-fatal; HTTP 409 conflicts are handled above.
      debugPrint('⚠️ Device binding network error (non-fatal): $e');
      if (e is DioException && e.response?.statusCode == 409) {
        return false;
      }
      return true;
    }
  }

  static String? _extractSubmissionMessage(dynamic data) {
    if (data is Map) {
      return data['Message']?.toString() ?? data['message']?.toString();
    }

    return data is String && data.trim().isNotEmpty ? data.trim() : null;
  }

  static String _localizePasswordMessage(String message, String language) {
    if (language != 'ar') return message;

    switch (message) {
      case 'Wrong old password':
        return 'كلمة المرور القديمة خاطئة';
      case 'Customer password has been changed':
        return 'تم تغيير كلمة المرور بنجاح';
      case 'Record not found':
        return 'لا يوجد سجل';
      default:
        return message;
    }
  }
}
