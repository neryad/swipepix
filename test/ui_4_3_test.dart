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
  testWidgets(
    'U2 quick cleanup has no See all; albums keeps See all and navigates',
    (tester) async {
      final repo = FakeGallery()
        ..fakeAlbums = [
          GalleryAlbum(
            id: 'a1',
            name: 'Camera',
            mediaCount: 1,
            coverMedia: MediaAsset(id: 'p1', createdAt: DateTime(2026)),
          ),
        ];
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
      container.read(routerProvider).go('/gallery');
      await tester.pumpAndSettle();

      expect(find.text('Quick cleanup'), findsOneWidget);
      final quickCleanupSection = find
          .ancestor(
            of: find.text('Quick cleanup'),
            matching: find.byType(Column),
          )
          .first;
      expect(
        find.descendant(
          of: quickCleanupSection,
          matching: find.text('See all'),
        ),
        findsNothing,
      );

      final seeAll = find.widgetWithText(TextButton, 'See all');
      expect(seeAll, findsOneWidget);
      await tester.ensureVisible(seeAll);
      await tester.tap(seeAll);
      await tester.pumpAndSettle();
      expect(find.text('Albums'), findsOneWidget);
    },
  );

  testWidgets('U4 delete review has no fake chevron', (tester) async {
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
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/gallery');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start reviewing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete').first);
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/cleanup/review');
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
  });

  testWidgets('U7 onboarding has single primary CTA', (tester) async {
    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [
        galleryRepositoryProvider.overrideWithValue(repo),
        localStoreProvider.overrideWithValue(MemoryLocalStore()),
      ],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    // onboarding not completed
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(FilledButton, 'Explore my library'),
      findsOneWidget,
    );
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets(
    'U3 empty session uses AppEmptyState with title body and action',
    (tester) async {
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
        UncontrolledProviderScope(
          container: container,
          child: const SwipePixApp(),
        ),
      );
      await tester.pumpAndSettle();
      container.read(routerProvider).go('/cleanup');
      await tester.pumpAndSettle();

      expect(find.text('No cleanup session'), findsOneWidget);
      expect(
        find.text(
          'Start a cleanup from your library to review photos and videos.',
        ),
        findsOneWidget,
      );
      expect(find.text('Back to library'), findsOneWidget);
    },
  );

  testWidgets('U6 language and theme bottom sheets mark active option', (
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
    container.read(themeProvider.notifier).select(ThemeMode.dark);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/settings');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    // English is active
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('U9 unsupported access shows AppEmptyState with l.unsupported', (
    tester,
  ) async {
    final repo = FakeGallery()..permission = GalleryAccess.unsupported;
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
    container.read(routerProvider).go('/gallery');
    await tester.pumpAndSettle();

    expect(
      find.text('Open SwipePix on Android or iOS to access your library.'),
      findsWidgets,
    );
  });
}
