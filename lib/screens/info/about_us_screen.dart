import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/constants/colors.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';
import 'package:smartfujairah/providers/language_provider.dart';
import 'package:smartfujairah/widgets/executive_sliver_header.dart';

class AboutUsScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;

  const AboutUsScreen({super.key, this.onBack});

  @override
  ConsumerState<AboutUsScreen> createState() => _AboutUsScreenState();
}

class _AboutUsScreenState extends ConsumerState<AboutUsScreen> {
  bool get _isAr => ref.read(languageProvider).isRTL;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final t = ref.watch(languageProvider.notifier);

    return Directionality(
      textDirection: _isAr ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            ExecutiveSliverHeader(
              title: t.t('aboutUs.title'),
              subtitle: t.t('notifications.municipality'),
              category: t.t('aboutUs.category'),
              icon: Icons.info_rounded,
              isArabic: _isAr,
              bottomWaveColor: scheme.surface,
              onBack:
                  widget.onBack ??
                  () {
                    Navigator.pop(context);
                    RouteTracker.updateAfterPop(context);
                  },
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // About info card
                  _buildGradientInfoCard(t, scheme, isDark),
                  const SizedBox(height: 16),

                  // Vision
                  _buildContentCard(
                    icon: Icons.remove_red_eye_rounded,
                    iconColor: Colors.blue.shade600,
                    title: t.t('aboutUs.vision'),
                    description: t.t('aboutUs.visionText'),
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),

                  // Mission
                  _buildContentCard(
                    icon: Icons.trending_up_rounded,
                    iconColor: Colors.orange.shade600,
                    title: t.t('aboutUs.mission'),
                    description: t.t('aboutUs.missionText'),
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),

                  // Values section
                  _buildSectionHeader(
                    t.t('aboutUs.values'),
                    Icons.star_rounded,
                    scheme,
                    isDark,
                  ),
                  const SizedBox(height: 12),
                  _buildValueCard(
                    icon: Icons.emoji_events_rounded,
                    title: t.t('aboutUs.excellence'),
                    desc: t.t('aboutUs.excellenceText'),
                    color: Colors.amber,
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 10),
                  _buildValueCard(
                    icon: Icons.lightbulb_rounded,
                    title: t.t('aboutUs.innovation'),
                    desc: t.t('aboutUs.innovationText'),
                    color: Colors.purple,
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 10),
                  _buildValueCard(
                    icon: Icons.eco_rounded,
                    title: t.t('aboutUs.sustainability'),
                    desc: t.t('aboutUs.sustainabilityText'),
                    color: Colors.green,
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 10),
                  _buildValueCard(
                    icon: Icons.shield_rounded,
                    title: t.t('aboutUs.integrity'),
                    desc: t.t('aboutUs.integrityText'),
                    color: Colors.blue,
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),

                  // Achievements section
                  _buildSectionHeader(
                    t.t('aboutUs.achievements'),
                    Icons.workspace_premium_rounded,
                    scheme,
                    isDark,
                  ),
                  const SizedBox(height: 12),
                  _buildAchievementRow(
                    achievements: [
                      _Achievement(
                        icon: Icons.apps_rounded,
                        label: t.t('aboutUs.servicesLabel'),
                        value: t.t('aboutUs.services'),
                        color: Colors.blue.shade600,
                      ),
                      _Achievement(
                        icon: Icons.thumb_up_rounded,
                        label: t.t('aboutUs.satisfactionLabel'),
                        value: t.t('aboutUs.satisfaction'),
                        color: Colors.green.shade600,
                      ),
                      _Achievement(
                        icon: Icons.access_time_rounded,
                        label: t.t('aboutUs.responseLabel'),
                        value: t.t('aboutUs.response'),
                        color: Colors.purple.shade600,
                      ),
                    ],
                    scheme: scheme,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),

                  // Footer
                  _buildFooter(t, scheme, isDark),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGradientInfoCard(
    LanguageNotifier t,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [kGradStart, kGradMiddle, kGradEnd],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.account_balance_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.t('aboutUs.title'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.t('aboutUs.subtitle'),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: .55),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: .12)),
            ),
            child: Text(
              t.t('aboutUs.aboutUsText'),
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withValues(alpha: .85),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: isDark ? .15 : .08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    IconData icon,
    ColorScheme scheme,
    bool isDark,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: kGradMiddle.withValues(alpha: isDark ? .12 : .08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: kGradMiddle, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildValueCard({
    required IconData icon,
    required String title,
    required String desc,
    required MaterialColor color,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? .15 : .08),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color.shade600, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAchievementRow({
    required List<_Achievement> achievements,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Row(
      children: achievements.asMap().entries.map((entry) {
        final a = entry.value;
        final isLast = entry.key == achievements.length - 1;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: isLast ? 0 : 8),
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [a.color, a.color.withValues(alpha: .8)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: a.color.withValues(alpha: .25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(a.icon, color: Colors.white, size: 20),
                ),
                const SizedBox(height: 10),
                Text(
                  a.value,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  a.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white.withValues(alpha: .6),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFooter(LanguageNotifier t, ColorScheme scheme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surfaceContainerHigh
            : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .15 : .3),
        ),
      ),
      child: Center(
        child: Text(
          t.t('copyright'),
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
        ),
      ),
    );
  }
}

class _Achievement {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _Achievement({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
}
