import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/providers/wallet/building_transactions_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/common/empty_view.dart';
import 'package:smartfujairah/widgets/common/error_view.dart';
import 'package:smartfujairah/widgets/wallet/building_permits_widget.dart';
import 'package:smartfujairah/widgets/common/language_picker.dart';

class BuildingPermitsScreen extends ConsumerWidget {
  final String userId;
  final String customerType;
  final String lang;

  const BuildingPermitsScreen({
    super.key,

    required this.userId,
    required this.customerType,
    required this.lang,
  });

  int get _custTypeInt => customerType == '0'
      ? 1
      : 0; // 0 for customer and 1 for Company in website

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final langN = ref.read(languageProvider.notifier);
    final isAr = ref.watch(languageProvider) == 'ar';
    final params = (
      custId: userId,
      custType: _custTypeInt,
      lang: isAr ? 'ar' : 'en',
    );
    final async = ref.watch(buildingPermitsProvider(params));

    Future<void> onRefresh() async {
      ref.refresh(buildingPermitsProvider(params));
      await ref.read(buildingPermitsProvider(params).future).catchError((_) {});
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0F172A)
            : const Color(0xFFF1F5F9),
        body: Column(
          children: [
            PermitsHeader(
              onBack: context.pop,
              onToggleLang: () => showLanguagePicker(context, ref),
              isAr: isAr,
              totalCount: async.valueOrNull?.length,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                color: headerPrimary,
                backgroundColor: isDark
                    ? const Color(0xFF1E293B)
                    : Colors.white,
                strokeWidth: 2.5,
                child: async.when(
                  loading: () => const SingleChildScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: 400,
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
                      onRetry: () =>
                          ref.refresh(buildingPermitsProvider(params)),
                      titleEn: 'Failed to Load Permits',
                      titleAr: 'تعذّر تحميل التصاريح',
                    ),
                  ),
                  data: (permits) => permits.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: EmptyView(
                            isAr: isAr,
                            icon: Icons.business_rounded,
                            titleEn: 'No Building Permits Found',
                            titleAr: 'لا توجد تراخيص بناء',
                            subtitleEn: 'No building permits are linked to your account.',
                            subtitleAr: 'لا توجد تراخيص بناء مرتبطة بحسابك.',
                          ),
                        )
                      : PermitList(permits: permits),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
