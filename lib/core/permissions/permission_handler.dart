import 'package:permission_handler/permission_handler.dart';

Future<bool> requestCameraPermission() async {
  var status = await Permission.camera.status;
  if (!status.isGranted) {
    status = await Permission.camera.request();
  }
  return status.isGranted;
}

Future<bool> ensureCameraPermission() async {
  final status = await Permission.camera.status;

  if (status.isGranted || status.isLimited) {
    return true;
  }

  final result = await Permission.camera.request();

  if (result.isPermanentlyDenied) {
    openAppSettings();
    return false;
  }

  return result.isGranted;
}
