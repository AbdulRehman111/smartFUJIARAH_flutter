// import 'dart:convert';
// import 'dart:io';

// import 'package:dio/dio.dart';
// import 'package:open_filex/open_filex.dart';
// import 'package:path/path.dart' as p;
// import 'package:path_provider/path_provider.dart';

// class ProtectedFileService {
//   final Dio dio;
//   final String username;
//   final String password;

//   ProtectedFileService({
//     required this.dio,
//     required this.username,
//     required this.password,
//   });

//   Future<void> openFile(String fileUrl) async {
//     if (fileUrl.trim().isEmpty) {
//       throw Exception('Invalid file URL');
//     }

//     final uri = Uri.parse(fileUrl);

//     if (uri.scheme != 'https' || uri.host != 'api.fujmun.gov.ae') {
//       throw Exception('Invalid or unauthorized file URL');
//     }

//     final credentials = base64Encode(utf8.encode('$username:$password'));

//     final response = await dio.get<List<int>>(
//       fileUrl,
//       options: Options(
//         responseType: ResponseType.bytes,
//         headers: {
//           HttpHeaders.authorizationHeader: 'Basic $credentials',
//           HttpHeaders.acceptHeader: '*/*',
//         },
//         validateStatus: (status) =>
//             status != null && status >= 200 && status < 300,
//       ),
//     );

//     final bytes = response.data;

//     if (bytes == null || bytes.isEmpty) {
//       throw Exception('The requested file is empty');
//     }

//     final fileName = _getFileName(response: response, uri: uri);

//     final directory = await getTemporaryDirectory();

//     final file = File(p.join(directory.path, fileName));

//     await file.writeAsBytes(bytes, flush: true);

//     final result = await OpenFilex.open(file.path);

//     if (result.type != ResultType.done) {
//       throw Exception(
//         result.message.isNotEmpty ? result.message : 'Unable to open the file',
//       );
//     }
//   }

//   String _getFileName({
//     required Response<List<int>> response,
//     required Uri uri,
//   }) {
//     final disposition = response.headers.value('content-disposition') ?? '';

//     final match = RegExp(
//       r'''filename\*?=(?:UTF-8'' )?["']?([^"';]+)''',
//       caseSensitive: false,
//     ).firstMatch(disposition);

//     if (match != null) {
//       final name = Uri.decodeComponent(match.group(1)!.trim());

//       if (name.isNotEmpty) {
//         return p.basename(name);
//       }
//     }

//     if (uri.pathSegments.isNotEmpty) {
//       final name = uri.pathSegments.last;

//       if (name.contains('.')) {
//         return p.basename(Uri.decodeComponent(name));
//       }
//     }

//     return 'attachment_${DateTime.now().millisecondsSinceEpoch}';
//   }
// }
