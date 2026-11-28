import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/app/app.dart';
import 'package:swipepix/core/data/local_store.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/onboarding/application/onboarding_controller.dart';
import 'package:swipepix/features/settings/application/preferences.dart';

import 'gallery_controller_test.dart' show FakeGallery;

void main() {
  testWidgets(
    'shows storage degraded warning when storageDegradedProvider is true',
    (tester) async {
      final repo = FakeGallery();
      final container = ProviderContainer(
        overrides: [
          galleryRepositoryProvider.overrideWithValue(repo),
          localStoreProvider.overrideWithValue(MemoryLocalStore()),
          storageDegradedProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);
      container.read(onboardingProvider.notifier).complete();
      container.read(localeProvider.notifier).select(const Locale('en'));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SwipePixApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(routerProvider).go('/gallery');
      await tester.pumpAndSettle();
      expect(
        find.text(
          "Your preferences and session can't be saved on this device.",
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('does not show storage degraded warning when false', (
    tester,
  ) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(repo),
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
        storageDegradedProvider.overrideWithValue(false),
      ],
    );
    addTearDown(container.dispose);
    container.read(onboardingProvider.notifier).complete();
    container.read(localeProvider.notifier).select(const Locale('en'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/gallery');
    await tester.pumpAndSettle();
    expect(
      find.text("Your preferences and session can't be saved on this device."),
      findsNothing,
    );
  });
}
