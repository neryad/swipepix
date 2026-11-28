import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/app/app.dart';
import 'package:swipepix/core/data/local_store.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/features/onboarding/application/onboarding_controller.dart';
import 'package:swipepix/features/settings/application/preferences.dart';

import 'gallery_controller_test.dart' show FakeGallery;

void main() {
  testWidgets('deep link to album without permission shows permission state', (
    tester,
  ) async {
    final repo = FakeGallery()..permission = GalleryAccess.denied;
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
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    await container.read(galleryProvider.notifier).refresh();
    container.read(routerProvider).go('/album/x');
    await tester.pumpAndSettle();

    expect(find.text('This album is no longer available.'), findsNothing);
    expect(find.text('Allow photo and video access'), findsOneWidget);
  });

  testWidgets('album not found with permission shows albumNotFound', (
    tester,
  ) async {
    final repo = FakeGallery()..permission = GalleryAccess.authorized;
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
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    await container.read(galleryProvider.notifier).refresh();
    container.read(routerProvider).go('/album/x');
    await tester.pumpAndSettle();

    expect(find.text('This album is no longer available.'), findsOneWidget);
  });
}
