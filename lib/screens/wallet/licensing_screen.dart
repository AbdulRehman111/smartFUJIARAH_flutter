import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';

import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/licensing_rental_provider.dart';
import 'package:smartfujairah/widgets/common/empty_view.dart';
import 'package:smartfujairah/widgets/common/error_view.dart';
import 'package:smartfujairah/widgets/wallet/licensing_widgets.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class LicensingScreen extends ConsumerWidget {
  final String userId;
  final String customerType;

  const LicensingScreen({
    super.key,

    required this.userId,
    required this.customerType,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang = ref.watch(languageProvider);
    final langN = ref.read(languageProvider.notifier);
    final isAr = lang.isRTL;
    final params = (custId: userId, custType: customerType);
    final licensesAsync = ref.watch(licensingProvider(params));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: isDark
              ? const Color(0xFF0F172A)
              : const Color(0xFFEEF2F7),
          body: Column(
            children: [
              LicensingHeader(
                isAr: isAr,

                onToggleLang: () => showLanguagePicker(context, ref),
                totalCount: licensesAsync.valueOrNull?.length,
              ),
              Expanded(
                child: licensesAsync.when(
                  loading: () => const SingleChildScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: 300,
                      child: Center(
                        child: CircularProgressIndicator(color: headerPrimary),
                      ),
                    ),
                  ),
                  error: (e, _) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ErrorView(
                      isAr: isAr,
                      message: e.toString(),
                      onRetry: () => ref.refresh(licensingProvider(params)),
                      titleEn: 'Failed to Load Licenses',
                      titleAr: 'تعذّر تحميل التراخيص',
                    ),
                  ),
                  data: (licenses) => licenses.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: EmptyView(
                            isAr: isAr,
                            icon: Icons.receipt_long_rounded,
                            titleEn: 'No Licenses Found',
                            titleAr: 'لا توجد تراخيص',
                            subtitleEn:
                                'No trade licenses are linked to your account.',
                            subtitleAr: 'لا توجد تراخيص تجارية مرتبطة بحسابك.',
                          ),
                        )
                      : LicenseList(licenses: licenses, isAr: isAr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
