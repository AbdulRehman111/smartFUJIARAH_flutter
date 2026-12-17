import 'dart:convert';
import 'dart:io';

Future<Map<String, dynamic>> createAttachment2(File file, String type) async {
  List<int> bytes = await file.readAsBytes();
  String base64Data = base64Encode(bytes);

  return {
    "type": type,
    "file": base64Data,
    "fileName": file.path.split('/').last,
  };
}
