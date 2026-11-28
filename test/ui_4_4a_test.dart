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
  testWidgets('review screen no overflow at textScaler 2.0', (tester) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(repo),
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
      ],
    );
    addTearDown(container.dispose);
    container.read(onboardingProvider.notifier).complete();
    container.read(localeProvider.notifier).select(const Locale('en'));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          textScaler: TextScaler.linear(2.0),
          size: Size(400, 800),
        ),
        child: UncontrolledProviderScope(
          container: container,
          child: const SwipePixApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/gallery');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start reviewing'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('completed session no overflow at textScaler 2.0', (
    tester,
  ) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(repo),
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
      ],
    );
    addTearDown(container.dispose);
    container.read(onboardingProvider.notifier).complete();
    container.read(localeProvider.notifier).select(const Locale('en'));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          textScaler: TextScaler.linear(2.0),
          size: Size(400, 800),
        ),
        child: UncontrolledProviderScope(
          container: container,
          child: const SwipePixApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/gallery');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start reviewing'));
    await tester.pumpAndSettle();
    // complete 1 photo
    await tester.tap(find.byTooltip('Keep').first);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding no overflow at textScaler 2.0', (tester) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(repo),
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
      ],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          textScaler: TextScaler.linear(2.0),
          size: Size(400, 800),
        ),
        child: UncontrolledProviderScope(
          container: container,
          child: const SwipePixApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
