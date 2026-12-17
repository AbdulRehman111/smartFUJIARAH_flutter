import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/utils/dialogs.dart';

class ExitHandler extends ConsumerWidget {
  final Widget child;
  const ExitHandler({super.key, required this.child});

  Future<bool> _showExitDialog(BuildContext context, WidgetRef ref) async {
    final shouldExit = await DialogUtils.showExitConfirmation(context, ref);
    if (shouldExit) {
      SystemNavigator.pop();
    }
    return false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (!Navigator.of(context).canPop()) {
          await _showExitDialog(context, ref);
        }
      },
      child: child,
    );
  }
}
