import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/features/onboarding/presentation/welcome_screen.dart';
import 'package:swipepix/app/design_system.dart';
import 'package:swipepix/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'onboarding demo caption does not overlap card at 360x640 and 1.3x text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final palette = SwipePixPalette.fromBrightness(Brightness.light);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
            disableAnimations: true,
          ),
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            theme: ThemeData(
              useMaterial3: true,
              extensions: [palette],
              colorScheme: ColorScheme.fromSeed(seedColor: palette.accent),
            ),
            home: const Scaffold(body: WelcomeScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final caption = find.text('Swipe left to delete · right to keep');
      expect(caption, findsOneWidget);

      final card = find.byWidgetPredicate((w) {
        if (w is! Container) return false;
        final d = w.decoration;
        return d is BoxDecoration &&
            d.gradient is LinearGradient &&
            d.borderRadius == BorderRadius.circular(28);
      });
      expect(card, findsOneWidget);

      final captionRect = tester.getRect(caption);
      final cardRect = tester.getRect(card);
      expect(captionRect.overlaps(cardRect), isFalse);
    },
  );
}
