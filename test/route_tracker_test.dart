import 'package:flutter_test/flutter_test.dart';
import 'package:smartfujairah/core/helper/route_tracker.dart';

void main() {
  group('RouteTracker pop target resolution', () {
    test('uses the previous child route when popping to a shell root', () {
      final resolvedPath = RouteTracker.resolvePopTargetPath(
        '/service-categories',
        '/service-categories/service-list',
      );

      expect(resolvedPath, '/service-categories/service-list');
    });

    test(
      'falls back to parent route when the previous route is not a child',
      () {
        final resolvedPath = RouteTracker.resolvePopTargetPath(
          '/service-categories',
          '/wallet',
        );

        expect(resolvedPath, isNull);
      },
    );
  });
}
