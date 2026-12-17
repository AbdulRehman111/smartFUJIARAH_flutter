import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/lookup_models.dart';
import 'package:smartfujairah/network/apis_services.dart';

final countriesProvider = FutureProvider.autoDispose<List<LookupCountry>>((
  ref,
) async {
  final data = await Apis.getCountries();
  return data.map((e) => LookupCountry.fromJson(e)).toList();
});

final locationsProvider = FutureProvider.autoDispose<List<LookupLocation>>((
  ref,
) async {
  final data = await Apis.getLocations();
  return data.map((e) => LookupLocation.fromJson(e)).toList();
});

final emiratesProvider = FutureProvider.autoDispose<List<LookupEmirate>>((
  ref,
) async {
  final data = await Apis.getEmirates();
  return data.map((e) => LookupEmirate.fromJson(e)).toList();
});

final emirateCitiesProvider = FutureProvider.autoDispose<List<LookupCity>>((
  ref,
) async {
  final data = await Apis.getEmirateCities();
  return data.map((e) => LookupCity.fromJson(e)).toList();
});
