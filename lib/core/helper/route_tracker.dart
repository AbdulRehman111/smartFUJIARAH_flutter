import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/services/analytics_service.dart';

class RouteTracker extends RouteObserver<PageRoute<dynamic>> {
  static String currentScreenName = 'Home Screen';
  static String currentRoutePath = '/';
  static final List<({String name, String path})> _manualHistory = [];
  static bool ignoreNextPop = false;
  static final RouteTracker instance = RouteTracker._internal();
  static bool _isPopping = false;
  static String? _lastRouteBeforePop;
  static const Map<int, String> bottomNavScreenNames = {
    0: 'Home Screen',
    1: 'Service Categories',
    2: 'Quick Pay',
    3: 'Wallet',
    4: 'More',
  };

  static const Map<String, String> _routeScreenNames = {
    '/': 'Home Screen',
    '/login': 'Login Screen',
    '/walkthrough': 'Walkthrough',
    '/tawasul': 'Tawasul',
    '/kml-map': 'KML Map',

    '/webview': 'WebView',

    // Suggestions & Complaints
    '/suggestions&complaints': 'Suggestions & Complaints',
    '/suggestions&complaints/Suggestions_ideas': 'Suggestions Ideas',
    '/suggestions&complaints/incident-details': 'Incident Details',
    '/suggestions&complaints/report_to_us': 'Report To Us',
    '/suggestions&complaints/complaintsfazzah': 'Fazzah Complaints',

    // Services
    '/service-categories': 'Service Categories',
    '/service-categories/service-list': 'Service List',
    '/service-categories/service-list/detail': 'Service Detail',
    '/service-categories/service-list/apply': 'Service Apply',

    // Quick Pay
    '/quickpay': 'Quick Pay',

    // Wallet
    '/wallet': 'Wallet',
    '/wallet/my-requests': 'My Requests',
    '/wallet/request-details': 'Request Details',
    '/wallet/old-request-search': 'Old Request Search',

    // More
    '/more': 'More',
    '/more/contact_us': 'Contact Us',
    '/more/media_news': 'Media & News',
    '/more/tawasul': 'Tawasul',
    '/more/tracking-request': 'Tracking Request',
    '/more/notifications': 'Notifications',
    '/more/my-address': 'My Address',
    '/more/where-am-i': 'Where Am I',
    '/more/user-notifications': 'User Notifications',
    '/more/my-incidents': 'My Incidents',

    // My Land
    '/more/myland': 'My Land',
    '/more/myland/reservation': 'Land Reservation',
    '/more/myland/management': 'Land Management',
    '/more/myland/simulator': 'Land Reservation Simulator',
    '/more/myland/plot-history': 'Plot History',

    // Think Green / Manjami
    '/more/thinkgreen': 'Think Green',
    '/more/manjami': 'Manjami',
    '/more/manjami/update-location': 'Update Location',
    '/more/manjami/leave_Requests_Manjami': 'Leave Requests',
    '/more/manjami/absence-management': 'Absence Management',
    '/more/manjami/foodSafetyInfo': 'Food Safety Info',
    '/more/manjami/findNearestRefrigerator': 'Find Nearest Refrigerator',
    '/more/manjami/points-management': 'Points Management',
    '/more/manjami/donateFood': 'Donate Food',
    '/more/manjami/usedFurniture': 'Used Furniture',
    '/more/manjami/oilComplaint': 'Oil Complaint',
    '/more/manjami/reportIncident': 'Report Incident',
    '/more/manjami/howToRecycle': 'How To Recycle',
    '/more/manjami/infoAndMedia': 'Info And Media',
    '/more/manjami/myHistory': 'My History',
    '/more/manjami/findNearestBins': 'Find Nearest Bins',
    '/more/manjami/authorizedPerson': 'Authorized Person',
    '/more/manjami/subscription': 'Subscription',
    '/more/manjami/inspection': 'ThinkGreen Inspection',
    '/more/manjami/manjamiInspectorProceedScreen': 'Manjami Inspector Proceed',
    '/more/manjami/manjamiInspectorScreen': 'Manjami Inspector',
    '/more/manjami/inspectorManjamiDetailScreen': 'Inspector Details',
    '/more/manjami/inspectorManjamiUpdateLocation': 'Inspector Update Location',
    '/more/manjami/topContributor': 'Top Contributors',

    // Ideas
    '/more/ideas': 'Ideas',
    '/more/ideas/idea-details/:id': 'Idea Details',

    // Settings/Profile/About
    '/more/settings': 'Settings',
    '/more/profile': 'Profile',
    '/more/about-us': 'About Us',
    '/more/favorites': 'My Favorites',
    '/more/faq': 'FAQ',
  };
  static const Set<String> _shellRootPaths = {
    '/',
    '/service-categories',
    '/quickpay',
    '/wallet',
    '/more',
  };

  RouteTracker._internal();
  factory RouteTracker() => instance;

  static String get activeScreenName => currentScreenName;

  static void pushScreen(String name) {
    final cleanName = _cleanScreenName(name);
    if (currentScreenName == cleanName) return;

    _manualHistory.add((name: currentScreenName, path: currentRoutePath));
    setScreenName(cleanName, source: 'manual_push');
  }

  static String? _matchedGoRouterPath(BuildContext context) {
    try {
      final router = GoRouter.of(context);
      final matches = router.routerDelegate.currentConfiguration.matches;

      for (final match in matches.reversed) {
        final location = _normalizePath(match.matchedLocation);

        if (location.isEmpty || location == '/') {
          continue;
        }

        return location;
      }
    } catch (e) {
      debugPrint('⚠️ RouteTracker._matchedGoRouterPath error: $e');
    }

    return null;
  }

  static String _currentGoRouterPath(BuildContext context) {
    final router = GoRouter.of(context);

    final uri = router.routerDelegate.currentConfiguration.uri;
    final matchedPath = _matchedGoRouterPath(context);
    final resolvedPath = matchedPath ?? uri.path;

    debugPrint("📌 GoRouter current URI = ${uri.path}");
    if (matchedPath != null) {
      debugPrint("📌 GoRouter matched location = $matchedPath");
    }

    return _normalizePath(resolvedPath.isEmpty ? '/' : resolvedPath);
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    super.didPop(route, previousRoute);

    _isPopping = true;

    final previousPath = _lastRouteBeforePop;

    debugPrint("📌 POP previous stored route = $previousPath");

    Future.delayed(const Duration(milliseconds: 200), () {
      final context = route.navigator?.context;

      if (context == null || !context.mounted) {
        _isPopping = false;
        return;
      }

      final router = GoRouter.of(context);

      final uri = router.routerDelegate.currentConfiguration.uri;
      final matchedPath = _matchedGoRouterPath(context);
      final path = _normalizePath(
        (matchedPath != null && matchedPath != '/') ? matchedPath : uri.path,
      );

      debugPrint("📌 POP resolved URI = $path");

      if (currentRoutePath != '/' &&
          !_shellRootPaths.contains(currentRoutePath) &&
          path == '/') {
        debugPrint("📌 Skip POP parent overwrite. Keeping $currentRoutePath");

        _isPopping = false;
        return;
      }

      // Restore the most relevant previous route when a shell root is reached.
      final popTargetPath = resolvePopTargetPath(path, previousPath);

      if (popTargetPath != null) {
        final screen =
            screenNameForPath(popTargetPath) ??
            _titleFromPath(popTargetPath) ??
            'Home Screen';

        _recordScreen(
          screen,
          routePath: popTargetPath,
          source: 'navigator_pop_parent',
        );

        _isPopping = false;
        return;
      }

      if (previousPath != null && previousPath != '/') {
        final parentPath = _getParentRoute(previousPath);

        if (parentPath != null) {
          final fallbackPath = parentPath == '/'
              ? (path == '/service-categories' ? '/service-categories' : path)
              : parentPath;

          final screen =
              screenNameForPath(fallbackPath) ??
              _titleFromPath(fallbackPath) ??
              'Home Screen';

          _recordScreen(
            screen,
            routePath: fallbackPath,
            source: 'navigator_pop_parent',
          );
        }

        _isPopping = false;
        return;
      }

      _recordScreen('Home Screen', routePath: '/', source: 'navigator_pop');

      _isPopping = false;
    });
  }

  static String? _getParentRoute(String path) {
    final normalized = _normalizePath(path);

    final parts = normalized.split('/').where((e) => e.isNotEmpty).toList();

    if (parts.length <= 1) {
      return '/';
    }

    parts.removeLast();

    return '/${parts.join('/')}';
  }

  static String? resolvePopTargetPath(
    String currentPath,
    String? previousPath,
  ) {
    final normalizedCurrent = _normalizePath(currentPath);
    final normalizedPrevious = previousPath == null
        ? null
        : _normalizePath(previousPath);

    if (normalizedPrevious == null || normalizedPrevious == '/') {
      return null;
    }

    if (!_shellRootPaths.contains(normalizedCurrent)) {
      return normalizedPrevious;
    }

    if (normalizedPrevious.startsWith('$normalizedCurrent/')) {
      return normalizedPrevious;
    }

    final parentPath = _getParentRoute(normalizedPrevious);

    if (parentPath != null &&
        parentPath != '/' &&
        parentPath != normalizedCurrent) {
      return parentPath;
    }

    return null;
  }

  static void popScreen() {
    if (_manualHistory.isEmpty) return;
    final previous = _manualHistory.removeLast();
    _recordScreen(
      previous.name,
      routePath: previous.path,
      source: 'manual_pop',
    );
  }

  static void updateAfterPop(BuildContext context) {
    Future.delayed(const Duration(milliseconds: 200), () {
      final uri = GoRouter.of(context).routerDelegate.currentConfiguration.uri;

      final path = _normalizePath(uri.path);

      debugPrint("📌 AFTER POP URI = $path");

      final screen = screenNameForPath(path) ?? currentScreenName;

      _recordScreen(screen, routePath: path, source: 'after_pop');
    });
  }

  static void setScreenName(String name, {String? routePath, String? source}) {
    _recordScreen(
      _cleanScreenName(name),
      routePath: routePath,
      source: source ?? 'manual',
    );
  }

  static void setBottomNavScreen(int index) {
    final name = bottomNavScreenNames[index] ?? 'Home Screen';

    final routePath = switch (index) {
      0 => '/',
      1 => '/service-categories',
      2 => '/quickpay',
      3 => '/wallet',
      4 => '/more',
      _ => currentRoutePath,
    };

    Future.delayed(const Duration(milliseconds: 200), () {
      _recordScreen(name, routePath: routePath, source: 'bottom_nav');
    });
  }

  static void trackCurrentRoute(
    BuildContext context, {
    String? fallbackScreenName,
    String source = 'go_router',
  }) {
    try {
      final routePath = _currentGoRouterPath(context);

      // Always resolve root route correctly
      // Always resolve root route correctly
      if (routePath == '/') {
        // Restore last child route after real pop
        if (source == 'navigator_pop' &&
            _lastRouteBeforePop != null &&
            _lastRouteBeforePop != '/' &&
            !_shellRootPaths.contains(_lastRouteBeforePop)) {
          final restorePath = _lastRouteBeforePop!;

          final restoreScreen =
              screenNameForPath(restorePath) ??
              _titleFromPath(restorePath) ??
              'Home Screen';

          debugPrint("📌 POP restore previous route: $restorePath");

          _recordScreen(
            restoreScreen,
            routePath: restorePath,
            source: 'navigator_pop_restore',
          );

          return;
        }

        // KEEP YOUR EXISTING CONDITION
        final currentIsSpecificChild =
            currentRoutePath != '/' &&
            !_shellRootPaths.contains(currentRoutePath);

        if (currentIsSpecificChild &&
            (source == 'shake_detected' ||
                source == 'tracked_route' ||
                source == 'go_router_push')) {
          debugPrint(
            "📌 Ignore root overwrite: keeping $currentRoutePath during $source",
          );

          return;
        }

        debugPrint("📌 Root route detected → Home Screen");

        _recordScreen('Home Screen', routePath: '/', source: source);

        return;
      }

      // Ignore shell overwrite first
      if (_shouldIgnoreShellUpdate(routePath, source)) {
        return;
      }

      final screenName =
          screenNameForPath(routePath) ??
          fallbackScreenName ??
          currentScreenName;

      if (_shouldKeepSpecificScreen(routePath, screenName, source)) {
        debugPrint(
          "📌 keeping specific screen: '$currentScreenName' ($currentRoutePath) during $source",
        );
        return;
      }

      _recordScreen(screenName, routePath: routePath, source: source);
    } catch (e, stack) {
      debugPrint('⚠️ RouteTracker.trackCurrentRoute error: $e');
      AnalyticsService.logError(e, stack);
    }
  }

  static bool _shouldIgnoreShellUpdate(String routePath, String source) {
    final cleanPath = _normalizePath(routePath);
    final currentPath = _normalizePath(currentRoutePath);

    if (!_shellRootPaths.contains(cleanPath)) {
      return false;
    }

    final currentIsChild =
        currentPath.startsWith('$cleanPath/') && currentPath != cleanPath;

    // Real back navigation
    if (_isPopping || source == 'navigator_pop' || source == 'go_router') {
      if (currentIsChild) {
        debugPrint("📌 Allow real back: $currentPath → $cleanPath");
        return false;
      }
    }

    // Ignore StatefulShell rebuilds only
    if (currentIsChild &&
        (source == 'tracked_route' ||
            source == 'shell_route' ||
            source == 'top_change' ||
            source == 'shake_detected')) {
      debugPrint("📌 Ignore shell rebuild: $cleanPath keeping $currentPath");

      return true;
    }

    return false;
  }

  static bool _shouldKeepSpecificScreen(
    String routePath,
    String nextScreenName,
    String source,
  ) {
    final cleanPath = _normalizePath(routePath);
    final currentPath = _normalizePath(currentRoutePath);

    if (!_shellRootPaths.contains(cleanPath)) {
      return false;
    }

    final comingFromChild =
        currentPath.startsWith('$cleanPath/') && currentPath != cleanPath;

    // Real back navigation
    if (source == 'navigator_pop' || source == 'after_pop') {
      return false;
    }

    // Ignore shell rebuild while a child is active
    if (comingFromChild &&
        (source == 'tracked_route' ||
            source == 'shell_route' ||
            source == 'shake_detected' ||
            source == 'go_router_push')) {
      debugPrint(
        "📌 Ignore parent update during rebuild: keeping $currentPath",
      );
      return true;
    }

    return false;
  }

  static String? screenNameForPath(String routePath) {
    final normalized = _normalizePath(routePath);

    // exact match first
    final exact = _routeScreenNames[normalized];

    if (exact != null) {
      return exact;
    }

    // longest matching path
    String? matchedPath;

    for (final path in _routeScreenNames.keys) {
      if (normalized.startsWith('$path/')) {
        if (matchedPath == null || path.length > matchedPath.length) {
          matchedPath = path;
        }
      }
    }

    if (matchedPath != null) {
      return _routeScreenNames[matchedPath];
    }

    return null;
  }

  static String _normalizePath(String path) {
    if (path.isEmpty) return '/';
    final withoutQuery = path.split('?').first;
    if (withoutQuery == '/') return '/';
    return withoutQuery.endsWith('/')
        ? withoutQuery.substring(0, withoutQuery.length - 1)
        : withoutQuery;
  }

  static String _cleanScreenName(String name) {
    final cleaned = name
        .trim()
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) return 'Unknown Screen';
    return cleaned
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          if (word.length <= 2 && word == word.toUpperCase()) return word;
          return word[0].toUpperCase() + word.substring(1);
        })
        .join(' ');
  }

  static String? _titleFromPath(String path) {
    if (path.isEmpty || path == '/') return 'Home Screen';
    final parts = path.split('/').where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) return 'Home Screen';
    return _cleanScreenName(parts.last);
  }

  static void _recordScreen(
    String screenName, {
    String? routePath,
    required String source,
  }) {
    final cleanName = _cleanScreenName(screenName);
    final cleanPath = routePath == null
        ? currentRoutePath
        : _normalizePath(routePath);

    // Skip if identical
    if (currentScreenName == cleanName && currentRoutePath == cleanPath) {
      return;
    }

    // Guard: don't let a shell root TrackedRoute overwrite a non-shell-root screen.
    // This happens because StatefulShellRoute.indexedStack keeps background
    // branches alive, and their TrackedRoute widgets fire even when not visible.
    // Prevent parent route overwrite
    if (source == 'tracked_route' &&
        cleanPath != currentRoutePath &&
        currentRoutePath.startsWith('$cleanPath/')) {
      debugPrint(
        "📌 Ignore parent tracked route '$cleanName' ($cleanPath), "
        "keeping child '$currentScreenName' ($currentRoutePath)",
      );

      return;
    }
    if (currentRoutePath != cleanPath) {
      _lastRouteBeforePop = currentRoutePath;
    }

    currentScreenName = cleanName;
    currentRoutePath = cleanPath;

    debugPrint("📌 current screen: '$cleanName' ($cleanPath) via $source");
    AnalyticsService.logScreenView(cleanName, routePath: cleanPath);
    AnalyticsService.logNavigation(
      screenName: cleanName,
      routePath: cleanPath,
      source: source,
    );
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    super.didPush(route, previousRoute);
    final name = route.settings.name;
    if (name != null && name.isNotEmpty) {
      setScreenName(name, routePath: name, source: 'navigator_push');
    }
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final name = newRoute?.settings.name;
    if (name != null && name.isNotEmpty) {
      setScreenName(name, routePath: name, source: 'navigator_replace');
    }
  }
}
