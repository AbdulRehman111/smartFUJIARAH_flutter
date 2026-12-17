import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/theme/app_tokens.dart';
import 'package:smartfujairah/core/translations/translations.dart';

class ErrorView extends StatelessWidget {
  final bool isAr;
  final String message;
  final VoidCallback onRetry;
  final String? titleEn;
  final String? titleAr;
  final String? languageCode;

  const ErrorView({
    super.key,
    required this.isAr,
    required this.message,
    required this.onRetry,
    this.titleEn,
    this.titleAr,
    this.languageCode,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final code = languageCode ?? (isAr ? 'ar' : 'en');
    final title =
        (isAr ? titleAr : titleEn) ?? Translations.get('common.error', code);
    final sanitized = message.replaceAll('Exception: ', '');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: failed.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.error_outline_rounded, size: 40, color: failed),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              sanitized,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant, height: 1.6),
            ),
            const SizedBox(height: AppSpacing.xl),
            Semantics(
              button: true,
              label: Translations.get('common.tryAgain', code),
              child: ElevatedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onRetry();
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(Translations.get('common.tryAgain', code)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
