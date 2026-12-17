import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/theme/app_tokens.dart';
import 'package:smartfujairah/core/translations/app_languages.dart';
import 'package:smartfujairah/providers/language_provider.dart';

Future<void> showLanguagePicker(BuildContext context, WidgetRef ref) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
    builder: (_) => const LanguagePickerSheet(),
  );
}

class LanguagePickerSheet extends ConsumerWidget {
  const LanguagePickerSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(languageProvider).languageCode;
    final translations = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              translations.t('lang.choose'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: AppLanguages.all.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final language = AppLanguages.all[index];
                  final selected = language.code == current;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: language.nativeName,
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: AppRadius.field,
                        side: BorderSide(
                          color: selected
                              ? kBrandMid
                              : scheme.outline.withValues(alpha: 0.18),
                        ),
                      ),
                      selected: selected,
                      selectedTileColor: kBrandMid.withValues(alpha: 0.08),
                      title: Text(
                        language.nativeName,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      subtitle: Text(language.englishName),
                      trailing: selected
                          ? const Icon(Icons.check_rounded, color: kBrandMid)
                          : null,
                      onTap: () async {
                        await ref
                            .read(languageProvider.notifier)
                            .setLanguage(language.code);
                        if (context.mounted) Navigator.pop(context);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
