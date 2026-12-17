import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';

class TrackedRoute extends StatefulWidget {
  final String screenName;

  /// Optional GoRouter path for this page
  final String? routePath;

  final Widget child;

  const TrackedRoute({
    super.key,
    required this.screenName,
    this.routePath,
    required this.child,
  });

  @override
  State<TrackedRoute> createState() => _TrackedRouteState();
}

class _TrackedRouteState extends State<TrackedRoute> {
  bool _tracked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_tracked) {
      _tracked = true;
      _trackScreen();
    }
  }

  @override
  void didUpdateWidget(covariant TrackedRoute oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.screenName != widget.screenName ||
        oldWidget.routePath != widget.routePath) {
      _trackScreen();
    }
  }

  String _currentPath() {
    try {
      final state = GoRouterState.of(context);

      debugPrint("📌 GoRouterState URI = ${state.uri.path}");

      return _normalize(state.uri.path);
    } catch (e) {
      final router = GoRouter.of(context);
      return _normalize(router.routerDelegate.currentConfiguration.uri.path);
    }
  }

  void _trackScreen() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        final currentPath = _currentPath();

        if (_isCurrentRoute(currentPath)) {
          RouteTracker.setScreenName(
            widget.screenName,
            routePath: widget.routePath,
            source: 'tracked_route',
          );
        } else {
          debugPrint(
            "📌 Skipped hidden route ${widget.routePath}, current=$currentPath",
          );
        }
      });
    });
  }

  bool _isCurrentRoute(String currentPath) {
    if (widget.routePath == null) return true;

    final expected = _normalize(widget.routePath!);
    final current = _normalize(currentPath);

    if (current == expected) {
      return true;
    }

    // child route inside shell navigator
    // if (current.endsWith(expected)) {
    //   return true;
    // }
    if (current == expected) {
      return true;
    }
    return false;
  }

  String _normalize(String path) {
    if (path.isEmpty) return "/";

    path = path.split('?').first;

    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }

    return path;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void handleBack(BuildContext context, {String fallback = '/'}) {
  final router = GoRouter.of(context);

  if (router.canPop()) {
    router.pop();
  } else {
    router.go(fallback);
  }
}
