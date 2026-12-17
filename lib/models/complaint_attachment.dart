import 'dart:convert';
import 'dart:io';

class ComplaintAttachment {
  final String fileName;
  final String file; // base64 string
  final String type; // "0" image, "1" video, "2" audio

  ComplaintAttachment({
    required this.fileName,
    required this.file,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
    "fileName": fileName,
    "file": file,
    "type": type,
  };
}

Future<ComplaintAttachment> createAttachment(File file, String typeCode) async {
  final bytes = await file.readAsBytes();
  final base64String = base64Encode(bytes);

  final fileName = file.path.split('/').last;

  return ComplaintAttachment(
    fileName: fileName,
    file: base64String,
    type: typeCode, // "0", "1", "2"
  );
}
