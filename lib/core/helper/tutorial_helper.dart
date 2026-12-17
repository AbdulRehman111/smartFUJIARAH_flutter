import 'package:flutter/material.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TutorialHelper {
  static const String _prefsKey = 'tutorial_shown';

  // ── Global Keys ────────────────────────────────────────────────────────
  static GlobalKey menuIconKey = GlobalKey();
  static GlobalKey themeIconKey = GlobalKey();
  static GlobalKey notificationIconKey = GlobalKey();
  static GlobalKey heroBannerKey = GlobalKey();
  static GlobalKey categoriesTitleKey = GlobalKey();
  static GlobalKey featuresSectionKey = GlobalKey();
  static GlobalKey announcementsTitleKey = GlobalKey();
  static GlobalKey langugaeToggleIconKey = GlobalKey();
  static GlobalKey userInfoSectionKey = GlobalKey();

  static final List<TargetFocus> tutorialTargets = [];

  // ── Init targets ──────────────────────────────────────────────────────
  static void initTutorialTargets() {
    debugPrint('🎯 [Tutorial] initTutorialTargets called');
    tutorialTargets.clear();
    tutorialTargets.addAll([
      _buildTarget(
        id: "langugaeToggle",
        keyTarget: langugaeToggleIconKey,
        title: "Language",
        description: "Tap here to switch between Arabic and English.",
        align: ContentAlign.bottom,
        shape: ShapeLightFocus.Circle,
      ),
      _buildTarget(
        id: "notificationIcon",
        keyTarget: notificationIconKey,
        title: "Notifications",
        description: "Tap here to view your notifications.",
        align: ContentAlign.bottom,
        shape: ShapeLightFocus.Circle,
      ),
      _buildTarget(
        id: "userInfo",
        keyTarget: userInfoSectionKey,
        title: "Your Profile",
        description: "View your name, account details, and login status here.",
        align: ContentAlign.bottom,
      ),
      _buildTarget(
        id: "announcementsTitle",
        keyTarget: announcementsTitleKey,
        title: "Announcements",
        description: "Stay updated with the latest news and notices from Fujairah Municipality.",
        align: ContentAlign.top,
      ),
      _buildTarget(
        id: "featuresSection",
        keyTarget: featuresSectionKey,
        title: "Government Services",
        description:
            "Browse and apply for government services quickly from here.",
        align: ContentAlign.top,
      ),
      _buildTarget(
        id: "menuIcon",
        keyTarget: menuIconKey,
        title: "More Options",
        description:
            "Access settings, more services, and your account details here.",
        align: ContentAlign.top,
        shape: ShapeLightFocus.Circle,
      ),
    ]);
    debugPrint(
      '🎯 [Tutorial] ${tutorialTargets.length} targets registered: '
      '${tutorialTargets.map((t) => t.identify).join(', ')}',
    );
  }

  // ── SharedPreferences helpers ─────────────────────────────────────────
  static Future<bool> hasShownTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getBool(_prefsKey) ?? false;
    debugPrint('🎯 [Tutorial] hasShownTutorial → $val');
    return val;
  }

  static Future<void> setTutorialShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, true);
    debugPrint('🎯 [Tutorial] marked as shown in SharedPreferences');
  }

  static Future<void> resetTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    debugPrint('🔄 [Tutorial] reset — cleared SharedPreferences key');
  }

  // ── Show tutorial ─────────────────────────────────────────────────────
  static Future<void> showTutorialIfNeeded({
    required BuildContext context,
    required ScrollController scrollController,
    GlobalKey? firstKey,
    List<TargetFocus>? targets,
  }) async {
    debugPrint('🎯 [Tutorial] showTutorialIfNeeded called');

    if (!context.mounted) {
      debugPrint('🎯 [Tutorial] ❌ context not mounted — aborting');
      return;
    }

    final shown = await hasShownTutorial();
    if (shown) {
      debugPrint('🎯 [Tutorial] already shown — skipping');
      return;
    }

    final List<TargetFocus> allTargets = targets ?? tutorialTargets;
    debugPrint('🎯 [Tutorial] total targets provided: ${allTargets.length}');

    if (allTargets.isEmpty) {
      debugPrint(
        '🎯 [Tutorial] ❌ no targets — call initTutorialTargets() first',
      );
      return;
    }

    // Wait for scroll controller to attach
    int attempts = 0;
    debugPrint('🎯 [Tutorial] waiting for scrollController...');
    while (!scrollController.hasClients) {
      await Future.delayed(const Duration(milliseconds: 80));
      if (!context.mounted) {
        debugPrint('🎯 [Tutorial] ❌ context unmounted while waiting');
        return;
      }
      if (++attempts > 30) {
        debugPrint('🎯 [Tutorial] ❌ timeout waiting for scrollController');
        return;
      }
    }
    debugPrint(
      '🎯 [Tutorial] scrollController attached after ${attempts * 80}ms',
    );

    // Extra frame delay so all GlobalKeys are fully rendered
    await Future.delayed(const Duration(milliseconds: 400));
    if (!context.mounted) {
      debugPrint('🎯 [Tutorial] ❌ context unmounted after delay');
      return;
    }

    // Log key states before filtering
    debugPrint('🎯 [Tutorial] checking key contexts:');
    for (final t in allTargets) {
      final hasKey = t.keyTarget != null;
      final hasCtx = t.keyTarget?.currentContext != null;
      final status = hasCtx
          ? '✅ rendered'
          : (hasKey ? '⚠️ key exists but no context' : '❌ null key');
      debugPrint('   → "${t.identify}": $status');
    }

    // Filter valid targets
    final validTargets = allTargets
        .where(
          (t) => t.keyTarget != null && t.keyTarget!.currentContext != null,
        )
        .toList();

    debugPrint(
      '🎯 [Tutorial] valid: ${validTargets.length}/${allTargets.length}',
    );

    if (validTargets.isEmpty) {
      debugPrint(
        '🎯 [Tutorial] ❌ no valid targets — keys not attached to widgets',
      );
      return;
    }

    // ── Pre-scroll to first target ────────────────────────────────────
    final firstTargetKey = validTargets.first.keyTarget;
    if (firstTargetKey?.currentContext != null) {
      debugPrint(
        '🎯 [Tutorial] pre-scrolling to first: "${validTargets.first.identify}"',
      );
      await scrollToCenter(firstTargetKey!);
      await Future.delayed(const Duration(milliseconds: 350));
      if (!context.mounted) return;
    }

    debugPrint('🎯 [Tutorial] ✅ showing coach marks...');

    // Track index to auto-scroll to next target
    int currentIndex = 0;

    final tutorial = TutorialCoachMark(
      targets: validTargets,
      colorShadow: Colors.black.withValues(alpha: 0.80),
      textSkip: "SKIP",
      paddingFocus: 8,
      opacityShadow: 0.80,

      // ── Auto-scroll to next target on tap ────────────────────────────
      onClickTarget: (target) async {
        debugPrint(
          '🎯 [Tutorial] tapped: "${target.identify}" (idx $currentIndex)',
        );
        currentIndex++;

        if (currentIndex < validTargets.length) {
          final nextKey = validTargets[currentIndex].keyTarget;
          if (nextKey?.currentContext != null) {
            debugPrint(
              '🎯 [Tutorial] → scrolling to next: '
              '"${validTargets[currentIndex].identify}"',
            );
            await Future.delayed(const Duration(milliseconds: 150));
            await scrollToCenter(nextKey!);
            await Future.delayed(const Duration(milliseconds: 200));
          } else {
            debugPrint(
              '🎯 [Tutorial] next target "${validTargets[currentIndex].identify}" '
              'has null context — skipping scroll',
            );
          }
        }
      },

      // ── Also scroll when user taps the overlay ───────────────────────
      onClickOverlay: (target) async {
        debugPrint('🎯 [Tutorial] overlay tapped on: "${target.identify}"');
        final nextIndex = currentIndex + 1;
        if (nextIndex < validTargets.length) {
          final nextKey = validTargets[nextIndex].keyTarget;
          if (nextKey?.currentContext != null) {
            debugPrint(
              '🎯 [Tutorial] overlay → scrolling to: '
              '"${validTargets[nextIndex].identify}"',
            );
            await scrollToCenter(nextKey!);
          }
        }
      },

      onFinish: () async {
        debugPrint('🎯 [Tutorial] ✅ finished all steps');
        await setTutorialShown();
      },

      onSkip: () {
        debugPrint('🎯 [Tutorial] ⏭ skipped by user');
        setTutorialShown();
        return true;
      },
    );

    if (context.mounted) {
      debugPrint('🎯 [Tutorial] calling tutorial.show()');
      tutorial.show(context: context);
    } else {
      debugPrint('🎯 [Tutorial] ❌ context unmounted before show()');
    }
  }

  // ── Scroll to center ──────────────────────────────────────────────────
  static Future<void> scrollToCenter(GlobalKey key) async {
    final ctx = key.currentContext;
    if (ctx == null) {
      debugPrint('🎯 [Tutorial] scrollToCenter — null context, skipping');
      return;
    }
    debugPrint('🎯 [Tutorial] ensureVisible for key ${key.hashCode}');
    await Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      alignment: 0.3, // slightly above center so coach mark text is visible
    );
  }

  // ── Build target ──────────────────────────────────────────────────────
  static TargetFocus _buildTarget({
    required String id,
    required GlobalKey? keyTarget,
    required String title,
    required String description,
    ShapeLightFocus shape = ShapeLightFocus.RRect,
    ContentAlign align = ContentAlign.bottom,
    double padding = 8,
  }) {
    return TargetFocus(
      identify: id,
      keyTarget: keyTarget,
      shape: shape,
      paddingFocus: padding,
      contents: [
        TargetContent(align: align, child: _buildCoachText(title, description)),
      ],
    );
  }

  // ── Coach text widget ─────────────────────────────────────────────────
  static Widget _buildCoachText(String title, String description) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.80),
              fontSize: 13,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
