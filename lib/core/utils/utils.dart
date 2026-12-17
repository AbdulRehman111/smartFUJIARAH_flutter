// -------------------- URL Helper --------------------
import 'dart:convert';
import 'dart:typed_data';

import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/models/user_model.dart';

String getNetworkFileUrl(String filePath) {
  // Ensure it starts with double slash
  if (!filePath.startsWith('//')) filePath = '/$filePath';

  // Replace backslashes with forward slashes
  filePath = filePath.replaceAll(r'\', '/');

  // Encode special characters properly
  final encodedPath = Uri.encodeFull(filePath);

  return "$downloadHandlerForWalletBasePath$encodedPath";
}

Uint8List base64ToImage(String base64String) {
  final cleanedBase64 = base64String.split(',').last;
  return base64Decode(cleanedBase64);
}

bool isOtpRequired(User user) {
  return !otpBypassUsers.contains(user.username.toLowerCase());
}
