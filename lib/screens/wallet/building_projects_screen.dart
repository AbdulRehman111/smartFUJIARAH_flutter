import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/models/building_project_model.dart';
import 'package:smartfujairah/providers/wallet/building_transactions_provider.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_header.dart';

class _FadeInItem extends StatefulWidget {
  final int delay;
  final Widget child;
  const _FadeInItem({required this.delay, required this.child});
  @override
  State<_FadeInItem> createState() => _FadeInItemState();
}

class _FadeInItemState extends State<_FadeInItem> {
  bool _visible = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      opacity: _visible ? 1.0 : 0.0,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        offset: _visible ? Offset.zero : const Offset(0, 0.08),
        child: widget.child,
      ),
    );
  }
}

class BuildingProjectsScreen extends ConsumerWidget {
  final String userId;
  final String customerType;

  const BuildingProjectsScreen({
    super.key,
    required this.userId,
    required this.customerType,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = ref.watch(languageProvider.select((s) => s.isRTL));
    final t = ref.read(languageProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final params = (custId: userId, custType: customerType);
    final async = ref.watch(buildingProjectsProvider(params));

    Future<void> onRefresh() async {
      ref.refresh(buildingProjectsProvider(params));
      await ref
          .read(buildingProjectsProvider(params).future)
          .catchError((_) {});
    }

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: Column(
          children: [
            ExecutiveHeader(
              title: t.t('buildingProjects.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('buildingProjects.category'),
              icon: Icons.construction_rounded,
              isArabic: isArabic,
              bottomWaveColor: scheme.surface,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                color: kGradMiddle,
                child: async.when(
                  loading: () => const SingleChildScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: 400,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: kGradMiddle,
                          strokeWidth: 3,
                        ),
                      ),
                    ),
                  ),
                  error: (e, _) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: _buildErrorState(
                      t,
                      e.toString(),
                      scheme,
                      isDark,
                      () => ref.refresh(buildingProjectsProvider(params)),
                    ),
                  ),
                  data: (projects) => projects.isEmpty
                      ? SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: _buildEmptyState(t, scheme, isDark),
                        )
                      : _ProjectList(
                          projects: projects,
                          scheme: scheme,
                          isDark: isDark,
                          t: t,
                          isArabic: isArabic,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── EMPTY STATE ───────────────────────────────────────────
  Widget _buildEmptyState(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 80, 32, 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark
                  ? scheme.surfaceContainerHigh
                  : scheme.surfaceContainerLowest,
              shape: BoxShape.circle,
              border: Border.all(
                color: scheme.outlineVariant.withValues(
                  alpha: isDark ? .4 : .6,
                ),
              ),
            ),
            child: Icon(
              Icons.business_rounded,
              size: 48,
              color: scheme.onSurfaceVariant.withValues(alpha: .4),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            t.t('buildingProjects.noProjects'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('buildingProjects.noProjectsDesc'),
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── ERROR STATE ───────────────────────────────────────────
  Widget _buildErrorState(
    LanguageNotifier t,
    String error,
    ColorScheme scheme,
    bool isDark,
    VoidCallback onRetry,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 60, 32, 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626)
                  .withValues(alpha: isDark ? .15 : .08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: Color(0xFFDC2626),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            t.t('buildingProjects.loadError'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGradStart, kGradMiddle, kGradEnd],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: kGradMiddle.withValues(alpha: .3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    t.t('buildingProjects.retry'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── PROJECT LIST ────────────────────────────────────────────
class _ProjectList extends StatelessWidget {
  final List<BuildingProjectModel> projects;
  final ColorScheme scheme;
  final bool isDark;
  final LanguageNotifier t;
  final bool isArabic;

  const _ProjectList({
    required this.projects,
    required this.scheme,
    required this.isDark,
    required this.t,
    required this.isArabic,
  });

  void _copyProjectId(BuildContext context, String projectId) {
    Clipboard.setData(ClipboardData(text: projectId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${t.t('buildingProjects.copied')} $projectId',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 6,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: projects.length + 1, // +1 for count header
      itemBuilder: (context, index) {
        if (index == 0) {
          return _FadeInItem(
            delay: 0,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          kGradStart.withValues(alpha: isDark ? .15 : .08),
                          kGradEnd.withValues(alpha: isDark ? .08 : .04),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: kGradStart.withValues(alpha: .2),
                        width: .5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [kGradStart, kGradEnd],
                          ).createShader(bounds),
                          child: const Icon(
                            Icons.construction_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${projects.length} ${t.t('buildingProjects.projectsCount')}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isDark ? kGradMiddle : kGradStart,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    t.t('buildingProjects.tapToCopy'),
                    style: TextStyle(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant.withValues(alpha: .5),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final project = projects[index - 1];
        return _FadeInItem(
          delay: index * 60,
          child: _buildProjectCard(context, project, index - 1),
        );
      },
    );
  }

  Widget _buildProjectCard(
    BuildContext context,
    BuildingProjectModel project,
    int index,
  ) {
    return GestureDetector(
      onTap: () => _copyProjectId(context, project.projectId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        height: 76,
        decoration: BoxDecoration(
          color: isDark
              ? scheme.surfaceContainerHigh
              : scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: isDark ? .4 : .6),
          ),
          boxShadow: isDark
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .03),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Row(
            children: [
              // ── Left gradient strip ──
              Container(
                width: 58,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [kGradStart, kGradMiddle, kGradEnd],
                  ),
                ),
                child: Stack(
                  children: [
                    // Gold top accent
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 2.5,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              kGold.withValues(alpha: .3),
                              kGold,
                              kGold.withValues(alpha: .3),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Icon with frosted circle
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .18),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: .25),
                            width: .5,
                          ),
                        ),
                        child: const Icon(
                          Icons.construction_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    // Number badge
                    Positioned(
                      bottom: 5,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .2),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .3),
                              width: .5,
                            ),
                          ),
                          child: Text(
                            (index + 1).toString().padLeft(2, '0'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 7,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Content ──
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Project ID
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              project.projectId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.copy_rounded,
                            size: 13,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: .4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Service name
                      Text(
                        project.service,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Badges
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: kGold.withValues(
                                alpha: isDark ? .12 : .08,
                              ),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: kGold.withValues(alpha: .3),
                                width: .5,
                              ),
                            ),
                            child: Text(
                              'ID: ${project.id}',
                              style: const TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: kGold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? kGradStart.withValues(alpha: .12)
                                  : kGradStart.withValues(alpha: .06),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: kGradStart.withValues(alpha: .15),
                                width: .5,
                              ),
                            ),
                            child: Text(
                              '${t.t('buildingProjects.serviceId')}: ${project.serviceId}',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: isDark ? kGradMiddle : kGradStart,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}
