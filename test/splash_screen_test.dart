import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travelmate/core/constants/app_constants.dart';
import 'package:travelmate/presentation/screens/splash/splash_screen.dart';
import 'package:travelmate/presentation/widgets/app_logo.dart';

void main() {
  // Pumps only the visual part of the splash (no timer / navigation) at a
  // given logical screen size.
  Future<void> pumpSplash(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: SplashContent()));
    // The spinner animates forever, so pump one frame instead of settling.
    await tester.pump();
  }

  const sizes = {
    'phone portrait': Size(411, 891),
    'phone landscape': Size(891, 411),
    'small phone': Size(320, 568),
  };

  for (final entry in sizes.entries) {
    testWidgets('splash content is centred with no overflow (${entry.key})',
        (tester) async {
      final screen = entry.value;
      await pumpSplash(tester, screen);

      // No RenderFlex overflow or other layout error.
      expect(tester.takeException(), isNull);

      final logo = tester.getRect(find.byType(AppLogo));
      final title = tester.getRect(find.text(AppConstants.appName));
      final tagline = tester.getRect(find.text(AppConstants.tagline));
      final spinner = tester.getRect(find.byType(CircularProgressIndicator));

      // Horizontally centred.
      for (final rect in [logo, title, tagline, spinner]) {
        expect(rect.center.dx, moreOrLessEquals(screen.width / 2, epsilon: 1));
      }

      // The whole group (logo to spinner) is vertically centred.
      final groupCentreY = (logo.top + spinner.bottom) / 2;
      expect(groupCentreY, moreOrLessEquals(screen.height / 2, epsilon: 1));

      // Everything is on screen.
      expect(logo.top, greaterThanOrEqualTo(0));
      expect(spinner.bottom, lessThanOrEqualTo(screen.height));
    });
  }
}
