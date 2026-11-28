import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/app/app.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/features/settings/application/preferences.dart';
import 'package:swipepix/features/cleanup/application/cleanup_controller.dart';
import 'package:swipepix/core/data/local_store.dart';
import 'package:swipepix/features/onboarding/application/onboarding_controller.dart';
import 'gallery_controller_test.dart' show FakeGallery;

void main() {
  testWidgets('Spanish onboarding, navigation and denied access recovery', (
    tester,
  ) async {
    final repo = FakeGallery()..permission = GalleryAccess.denied;
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('es'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Haz espacio para lo que importa'), findsOneWidget);
    expect(repo.requests, 0);
    await tester.scrollUntilVisible(find.text('Explorar mi galería'), 200);
    await tester.tap(find.text('Explorar mi galería'));
    await tester.pumpAndSettle();
    expect(find.text('Abrir ajustes del dispositivo'), findsOneWidget);
    expect(repo.reads, 0);
    await tester.tap(find.text('Permitir acceso a fotos y videos'));
    await tester.pumpAndSettle();
    expect(repo.requests, 1);
    container.read(localeProvider.notifier).select(const Locale('en'));
    container.read(themeProvider.notifier).select(ThemeMode.dark);
    await tester.pumpAndSettle();
    expect(find.text('SwipePix'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('limited empty library offers selection recovery', (
    tester,
  ) async {
    final repo = FakeGallery()
      ..permission = GalleryAccess.limited
      ..fetch = (_) async => [];
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    container.read(routerProvider).go('/gallery');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Change selected media'), findsOneWidget);
    expect(
      find.textContaining('No accessible photos or videos.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery sort selector changes the requested order', (
    tester,
  ) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    container.read(routerProvider).go('/gallery');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent media'), findsOneWidget);
    expect(find.text('Cleanup session'), findsNothing);

    await tester.tap(find.byTooltip('Sort by'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest first').last);
    await tester.pumpAndSettle();

    expect(container.read(galleryProvider).sort, GallerySort.oldest);
    expect(repo.requestedSorts.last, GallerySort.oldest);
  });

  testWidgets('gallery automatically loads another page near the end', (
    tester,
  ) async {
    final repo = FakeGallery()
      ..fetch = (offset) async => offset == 0
          ? List.generate(
              GalleryController.pageSize,
              (index) => MediaAsset(id: '$index', createdAt: DateTime(2026)),
            )
          : [MediaAsset(id: '60', createdAt: DateTime(2026))];
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    container.read(routerProvider).go('/gallery');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.reads, 1);

    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -10000),
      2000,
    );
    await tester.pumpAndSettle();

    expect(repo.reads, 2);
    expect(container.read(galleryProvider).photos, hasLength(61));
  });

  testWidgets('settings can reopen onboarding after it was completed', (
    tester,
  ) async {
    final store = MemoryLocalStore();
    await store.setBool(LocalStoreKeys.onboardingComplete, true);
    await store.setString(LocalStoreKeys.locale, 'en');
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View introduction'));
    await tester.pumpAndSettle();

    expect(find.text('Make room for what matters'), findsOneWidget);
    expect(find.text('Explore my library'), findsOneWidget);
  });

  testWidgets('completed onboarding opens gallery and resumes saved cleanup', (
    tester,
  ) async {
    final store = MemoryLocalStore();
    final repo = FakeGallery();
    final seed = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    seed.read(onboardingProvider.notifier).complete();
    final seedCleanup = seed.read(cleanupProvider.notifier);
    seedCleanup.start([
      MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
      MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
    ]);
    seedCleanup.markForDeletion();
    await seedCleanup.flushPersistence();
    seed.dispose();

    final container = ProviderContainer(
      overrides: [
        localStoreProvider.overrideWithValue(store),
        galleryRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SwipePix'), findsOneWidget);
    expect(find.text('Make room for what matters'), findsNothing);
    await tester.tap(find.text('Continue cleanup'));
    await tester.pumpAndSettle();

    expect(find.text('SwipePix'), findsOneWidget);
    expect(container.read(cleanupProvider).current?.id, 'two');
  });

  testWidgets(
    'system back from swipe review returns to gallery',
    (tester) async {
      final repo = FakeGallery()
        ..fetch = (_) async => [
          MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
          MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
        ];
      final container = ProviderContainer(
        overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      container.read(localeProvider.notifier).select(const Locale('en'));
      container.read(routerProvider).go('/gallery');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SwipePixApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start reviewing'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('active-media-one')), findsOneWidget);

      final screenSize =
          tester.view.physicalSize / tester.view.devicePixelRatio;
      await tester.dragFrom(
        Offset(1, screenSize.height / 2),
        Offset(screenSize.width * 0.6, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Recent media'), findsOneWidget);
      expect(container.read(cleanupProvider).current?.id, 'one');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('back button from swipe review returns to gallery', (
    tester,
  ) async {
    final repo = FakeGallery()
      ..fetch = (_) async => [
        MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
        MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
      ];
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    container.read(routerProvider).go('/gallery');
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start reviewing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back to library'));
    await tester.pumpAndSettle();

    expect(find.text('Recent media'), findsOneWidget);
    expect(container.read(cleanupProvider).current?.id, 'one');
  });

  testWidgets(
    'swipe flow marks, reviews, and deletes after review action',
    (tester) async {
      final repo = FakeGallery()
        ..fetch = (_) async => [
          MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
          MediaAsset(id: 'two', createdAt: DateTime(2026, 1, 2)),
        ];
      final container = ProviderContainer(
        overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      container.read(localeProvider.notifier).select(const Locale('en'));
      container.read(routerProvider).go('/gallery');
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SwipePixApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start reviewing'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('active-media-one')),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(container.read(cleanupProvider).pendingDeletion, {'one'});
      expect(repo.deleteCalls, 0);
      await tester.tap(find.byTooltip('1 marked'));
      await tester.pumpAndSettle();
      expect(find.text('Review before deleting'), findsOneWidget);
      expect(find.text('Delete permanently?'), findsNothing);
      expect(repo.deleteCalls, 0);

      final screenSize =
          tester.view.physicalSize / tester.view.devicePixelRatio;
      await tester.dragFrom(
        Offset(1, screenSize.height / 2),
        Offset(screenSize.width * 0.6, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Review before deleting'), findsNothing);
      expect(container.read(cleanupProvider).pendingDeletion, {'one'});
      await tester.tap(find.byTooltip('1 marked'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete 1 reviewed item'));
      await tester.pumpAndSettle();
      expect(repo.deleteCalls, 1);
      expect(container.read(cleanupProvider).pendingDeletion, isEmpty);
      expect(container.read(cleanupProvider).current?.id, 'two');
      expect(find.text('SwipePix'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('back to library warns before discarding marked items', (
    tester,
  ) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    final cleanup = container.read(cleanupProvider.notifier);
    cleanup.start([MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1))]);
    cleanup.markForDeletion();
    container.read(routerProvider).go('/cleanup');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Back to library'), 200);
    await tester.tap(find.text('Back to library'));
    await tester.pumpAndSettle();

    expect(find.text('Discard selection?'), findsOneWidget);
    expect(container.read(cleanupProvider).pendingDeletion, {'one'});

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();

    expect(find.text('Review before deleting'), findsOneWidget);
    expect(container.read(cleanupProvider).pendingDeletion, {'one'});
  });

  testWidgets('back to library leaves directly when nothing is marked', (
    tester,
  ) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    final cleanup = container.read(cleanupProvider.notifier);
    cleanup.start([MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1))]);
    cleanup.keep();
    container.read(routerProvider).go('/cleanup');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Back to library'), 200);
    await tester.tap(find.text('Back to library'));
    await tester.pumpAndSettle();

    expect(find.text('Recent media'), findsOneWidget);
    expect(container.read(cleanupProvider).hasSession, isFalse);
  });
}
