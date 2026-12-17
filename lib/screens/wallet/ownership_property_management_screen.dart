import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';

import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/providers/wallet/licensing_rental_provider.dart';
import 'package:smartfujairah/widgets/common/empty_view.dart';
import 'package:smartfujairah/widgets/common/error_view.dart';
import 'package:smartfujairah/widgets/wallet/property_management_widgets.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

// ignore: camel_case_types
class Ownership_PropertyManagementScreen extends ConsumerWidget {
  final String userId;
  final String customerType;

  const Ownership_PropertyManagementScreen({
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
    final propertiesAsync = ref.watch(landOwnershipProvider(params));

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
              : const Color(0xFFEEF4F0),
          body: Column(
            children: [
              OwnershipHeader(
                isAr: isAr,
                onBack: context.pop,
                onToggleLang: () => showLanguagePicker(context, ref),
                totalCount: propertiesAsync.valueOrNull?.length,
              ),
              Expanded(
                child: propertiesAsync.when(
                  loading: () => const Center(
                    child: SingleChildScrollView(
                      physics: AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: 300,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: headerPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  error: (e, _) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ErrorView(
                      isAr: isAr,
                      message: e.toString(),
                      onRetry: () => ref.refresh(landOwnershipProvider(params)),
                      titleEn: 'Failed to Load Properties',
                      titleAr: 'تعذّر تحميل العقارات',
                    ),
                  ),
                  data: (items) => items.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: EmptyView(
                            isAr: isAr,
                            icon: Icons.home_work_rounded,
                            titleEn: 'No Properties Found',
                            titleAr: 'لا توجد عقارات',
                            subtitleEn:
                                'No properties are linked to your account.',
                            subtitleAr: 'لا توجد عقارات مرتبطة بحسابك.',
                          ),
                        )
                      : PropertyList(items: items, isAr: isAr),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
