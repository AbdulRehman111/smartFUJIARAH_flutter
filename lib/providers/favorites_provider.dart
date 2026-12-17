import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ── Model ─────────────────────────────────────────────────────────────────
class FavoriteService {
  final String id;
  final String name;
  final String nameAr;
  final String serviceLink;
  final String iconUrl;
  final Map<String, dynamic>? serviceData; // Full API service map

  const FavoriteService({
    required this.id,
    required this.name,
    required this.nameAr,
    required this.serviceLink,
    required this.iconUrl,
    this.serviceData,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'nameAr': nameAr,
    'serviceLink': serviceLink,
    'iconUrl': iconUrl,
    if (serviceData != null) 'serviceData': serviceData,
  };

  factory FavoriteService.fromJson(Map<String, dynamic> j) => FavoriteService(
    id: j['id'] ?? '',
    name: j['name'] ?? '',
    nameAr: j['nameAr'] ?? '',
    serviceLink: j['serviceLink'] ?? '',
    iconUrl: j['iconUrl'] ?? '',
    serviceData: j['serviceData'] != null
        ? Map<String, dynamic>.from(j['serviceData'])
        : null,
  );

  // Build from API service map — stores the FULL map
  factory FavoriteService.fromServiceMap(Map<String, dynamic> s) =>
      FavoriteService(
        id: s['Id']?.toString() ?? '',
        name: s['Name']?.toString() ?? s['NameEn'] ?? '',
        nameAr: s['NameAr'] ?? s['Name'] ?? '',
        serviceLink: s['ServiceLink'] ?? '',
        iconUrl: s['iconUrl'] ?? s['Icon'] ?? '',
        serviceData: Map<String, dynamic>.from(s),
      );
}

// ── State ──────────────────────────────────────────────────────────────────
class FavoritesNotifier extends StateNotifier<List<FavoriteService>> {
  static const _key = 'user_favorites';

  FavoritesNotifier() : super([]) {
    _load();
  }
  Future<void> clearAll() async {
    state = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final list = (jsonDecode(raw) as List)
            .map((e) => FavoriteService.fromJson(e as Map<String, dynamic>))
            .toList();
        state = list;
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(state.map((e) => e.toJson()).toList()),
    );
  }

  bool isFavorite(String id) => state.any((f) => f.id == id);

  Future<void> toggle(FavoriteService service) async {
    if (isFavorite(service.id)) {
      state = state.where((f) => f.id != service.id).toList();
    } else {
      state = [...state, service];
    }
    await _save();
  }

  Future<void> remove(String id) async {
    state = state.where((f) => f.id != id).toList();
    await _save();
  }
}

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, List<FavoriteService>>(
      (_) => FavoritesNotifier(),
    );
