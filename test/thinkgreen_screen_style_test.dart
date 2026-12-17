import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/widgets/executive_header.dart';
import 'package:smartfujairah/widgets/thinkgreen/thinkgreen_screen_style.dart';

void main() {
  testWidgets('slightly reduces text while preserving user text scaling', (
    tester,
  ) async {
    var scaledSize = 0.0;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: ThinkGreenScreenStyle(
            child: Builder(
              builder: (context) {
                scaledSize = MediaQuery.textScalerOf(context).scale(20);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );

    expect(scaledSize, closeTo(28.8, 0.01));
  });

  testWidgets('uses dark-compatible card styling in dark theme', (
    tester,
  ) async {
    late ThemeData scopedTheme;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: ThinkGreenScreenStyle(
          child: Builder(
            builder: (context) {
              scopedTheme = Theme.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(scopedTheme.brightness, Brightness.dark);
    expect(scopedTheme.cardTheme.elevation, 0);
  });

  testWidgets('ExecutiveHeader renders its title and optional actions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: ExecutiveHeader(
              title: 'Screen title',
              subtitle: 'Screen subtitle',
              category: 'Think Green',
              icon: Icons.eco,
              isArabic: false,
              useSafeArea: false,
              actions: [
                IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('Screen title'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });
}
