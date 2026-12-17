import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/models/splash_config_model.dart';
import 'package:smartfujairah/services/remote_config_service.dart';

/// Provider for remote config service
final remoteConfigServiceProvider = Provider<RemoteConfigService>((ref) {
  return RemoteConfigService();
});

/// Provider to check if a specific feature is active
/// Usage: ref.watch(isFeatureActiveProvider('myland'))
final isFeatureActiveProvider = Provider.family<bool, String>((ref, featureId) {
  final remoteConfig = ref.watch(remoteConfigServiceProvider);
  return remoteConfig.isFeatureActive(featureId);
});

/// Provider for all active features
final activeFeaturesProvider = Provider<List<String>>((ref) {
  final remoteConfig = ref.watch(remoteConfigServiceProvider);
  return remoteConfig.getActiveFeatures();
});

// List provider — use this in _buildAnnouncements()
final announcementsProvider = Provider<List<AppAnnouncement>>((ref) {
  return ref.watch(remoteConfigServiceProvider).getAnnouncements();
});

// Single provider — backward compatible
final announcementProvider = Provider<AppAnnouncement?>((ref) {
  return ref.watch(remoteConfigServiceProvider).getAnnouncement();
});
final splashConfigProvider = Provider<SplashConfig>((ref) {
  return ref.watch(remoteConfigServiceProvider).getSplashConfig();
});
