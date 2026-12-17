import 'package:flutter/material.dart';

import 'package:smartfujairah/core/utils/l10n_helper.dart';
import 'package:smartfujairah/widgets/fujairah_loader.dart';

class TokenLoadingDialog {
  TokenLoadingDialog._();

  static final Set<Object> _owners = <Object>{};

  static DialogRoute<void>? _route;
  static NavigatorState? _navigator;

  /// Shows one shared loader and returns an ownership token.
  static Object? show(BuildContext context) {
    if (!context.mounted) return null;

    final owner = Object();
    _owners.add(owner);

    // A loader is already visible.
    if (_route != null) {
      return owner;
    }

    final navigator = Navigator.of(context, rootNavigator: true);

    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);

        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: theme.colorScheme.surface,
            elevation: 12,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GovLoader(size: 110),
                  const SizedBox(height: 22),
                  Text(
                    l10n(dialogContext, 'common.loading'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n(dialogContext, 'auth.establishingSecureConnection'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    _route = route;
    _navigator = navigator;

    navigator.push<void>(route);

    return owner;
  }

  /// Hides the loader when all owning requests finish.
  static void hide(Object? owner) {
    if (owner == null) return;

    _owners.remove(owner);

    // Another request is still using the loader.
    if (_owners.isNotEmpty) return;

    final route = _route;
    final navigator = _navigator;

    _route = null;
    _navigator = null;

    if (route != null &&
        route.isActive &&
        navigator != null &&
        navigator.mounted) {
      navigator.removeRoute(route);
    }
  }
}
