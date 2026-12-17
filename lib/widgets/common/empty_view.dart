import 'package:flutter/material.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/theme/app_tokens.dart';
import 'package:smartfujairah/core/translations/translations.dart';

class EmptyView extends StatelessWidget {
  final bool isAr;
  final IconData? icon;
  final String? titleEn;
  final String? titleAr;
  final String? subtitleEn;
  final String? subtitleAr;
  final String? languageCode;
  final VoidCallback? onRetry;

  const EmptyView({
    super.key,
    required this.isAr,
    this.icon,
    this.titleEn,
    this.titleAr,
    this.subtitleEn,
    this.subtitleAr,
    this.languageCode,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final code = languageCode ?? (isAr ? 'ar' : 'en');
    final title =
        (isAr ? titleAr : titleEn) ?? Translations.get('common.empty', code);
    final subtitle =
        (isAr ? subtitleAr : subtitleEn) ??
        Translations.get('common.emptySubtitle', code);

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
                gradient: LinearGradient(
                  colors: [
                    headerPrimary.withValues(alpha: 0.14),
                    headerSecondary.withValues(alpha: 0.20),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon ?? Icons.inbox_rounded,
                size: 44,
                color: headerPrimary,
              ),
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
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant, height: 1.6),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(Translations.get('common.tryAgain', code)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
