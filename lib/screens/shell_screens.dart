import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/login_status_provider.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart' as app_prefs;
import 'package:smartfujairah/providers/wallet/quick_pay_provider.dart';
import 'package:smartfujairah/providers/wallet/quickpay_prefill_provider.dart';

/// ShellScreen - Main app shell with bottom navigation
/// Uses StatefulShellRoute for proper tab state management
class ShellScreen extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const ShellScreen({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final languageNotifier = ref.read(languageProvider.notifier);
    final isRTL = lang.isRTL;
    final currentIndex = navigationShell.currentIndex;

    // REMOVED: RouteTracker.trackCurrentRoute() call here
    // TrackedRoute on each tab handles tracking correctly.

    return Directionality(
      textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;

          final location = GoRouter.of(context)
              .routerDelegate
              .currentConfiguration
              .uri
              .path;

          debugPrint("📌 Shell back pressed: $location");

          if (navigationShell.currentIndex != 0) {
            navigationShell.goBranch(0, initialLocation: false);

            RouteTracker.setBottomNavScreen(0);

            debugPrint("📌 Shell back → Home");
            return;
          }

          if (location == '/') {
            final shouldExit = await DialogUtils.showExitConfirmation(
              context,
              ref,
            );
            if (shouldExit) {
              SystemNavigator.pop();
            }
            return;
          }

          if (context.canPop()) {
            context.pop();
          }
        },
        child: Scaffold(
          body: navigationShell,
          bottomNavigationBar: NavigationBar(
            selectedIndex: currentIndex,
            onDestinationSelected: (index) async {
              // ✅ Clear QuickPay state when switching AWAY from QuickPay tab
              if (currentIndex == 2 && index != 2) {
                ref.read(quickPayProvider.notifier).reset();
                ref.read(quickPayPrefillProvider.notifier).state = null;
              }

              if (index == 0) {
                try {
                  final u = await app_prefs.UserPreferences.getUser();
                  if (!context.mounted) return;
                  if (u != null) {
                    ref
                        .read(loginStatusProvider.notifier)
                        .checkLoginStatus(u.encryptedUserID, context, ref: ref);
                  }
                } catch (e) {
                  debugPrint('❌ ShellScreen - Error checking login status: $e');
                }
              }

              navigationShell.goBranch(
                index,
                initialLocation: index == currentIndex,
              );

              RouteTracker.setBottomNavScreen(index);
            },
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: languageNotifier.t('nav.home'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.layers_outlined),
                selectedIcon: const Icon(Icons.layers),
                label: languageNotifier.t('nav.services'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.payment_outlined),
                selectedIcon: const Icon(Icons.payment_outlined),
                label: languageNotifier.t('nav.quickpay'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.account_balance_wallet_outlined),
                selectedIcon: const Icon(Icons.account_balance_wallet),
                label: languageNotifier.t('nav.wallet'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.more_horiz),
                selectedIcon: const Icon(Icons.more_horiz),
                label: languageNotifier.t('nav.more'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
