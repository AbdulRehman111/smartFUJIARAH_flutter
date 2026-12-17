// lib/providers/search_provider.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/network/apis_services.dart';

final searchQueryProvider = StateProvider<String>((ref) => '');

final allServicesProvider = FutureProvider.family<List<dynamic>, String>(
  (ref, languageCode) => Apis.getAllServices(languageCode),
);
