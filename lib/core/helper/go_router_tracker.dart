import 'package:flutter/material.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';

class GoRouterTracker extends NavigatorObserver {
  static bool ignoreNextGoRouterPop = false;

  static bool _shouldIgnorePop(Route route) {
    if (ignoreNextGoRouterPop) {
      ignoreNextGoRouterPop = false;
      return true;
    }

    if (route is! PageRoute) {
      return true;
    }

    return false;
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    super.didPop(route, previousRoute);

    if (_shouldIgnorePop(route)) {
      return;
    }

    Future.delayed(const Duration(milliseconds: 100), () {
      final context = route.navigator?.context;

      if (context == null || !context.mounted) {
        return;
      }

      RouteTracker.trackCurrentRoute(context, source: 'navigator_pop');
    });
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    super.didPush(route, previousRoute);

    // Ignore internal rebuild pushes
    if (route.settings.name == null) {
      return;
    }

    Future.delayed(const Duration(milliseconds: 200), () {
      final context = route.navigator?.context;

      if (context != null && context.mounted) {
        RouteTracker.trackCurrentRoute(context, source: 'go_router_push');
      }
    });
  }
}
