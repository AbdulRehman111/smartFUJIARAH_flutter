import 'dart:typed_data';

import 'package:smartfujairah/models/device_info_model.dart';

class ShakeReportData {
  String userId;
  String username;
  String fullName;
  String email;
  String contactNumber;
  final String screen;
  final String timestamp;
  final Uint8List? screenshot;
  final DeviceInfoData? deviceInfo;
  String comment;

  ShakeReportData({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.email,
    required this.contactNumber,
    required this.screen,
    required this.timestamp,
    this.screenshot,
    this.deviceInfo,
    this.comment = '',
  });

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'full_name': fullName,
    'email': email,
    'screen': screen,
    'timestamp': timestamp,
    'comment': comment,
    'user_contactNo': contactNumber,
    'screenshot_size_bytes': screenshot?.length ?? 0,
    if (deviceInfo != null) 'device_info': deviceInfo!.toJson(),
  };
}
