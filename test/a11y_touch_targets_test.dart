import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
  testWidgets('cleanup header back button has >= 48dp touch target', (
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
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to gallery and start a session
    container.read(routerProvider).go('/gallery');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start reviewing'));
    await tester.pumpAndSettle();

    final backFinder = find.byTooltip('Back to library');
    expect(backFinder, findsOneWidget);
    final size = tester.getSize(backFinder);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('cleanup undo button has >= 48dp touch target', (tester) async {
    final repo = FakeGallery()
      ..fetch = (_) async => [
        MediaAsset(id: '1', createdAt: DateTime(2026, 1, 1)),
        MediaAsset(id: '2', createdAt: DateTime(2026, 1, 2)),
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
    await tester.tap(find.text('Start reviewing'));
    await tester.pumpAndSettle();
    // Swipe right to keep -> creates undo
    await tester.tap(find.byIcon(Icons.check_rounded).first);
    await tester.pumpAndSettle();

    final undoFinder = find.byTooltip('Undo');
    expect(undoFinder, findsWidgets);
    // pick the circular action undo button (44->48) by checking size >=48 among undo widgets
    final sizes = undoFinder
        .evaluate()
        .map((e) => tester.getSize(find.byWidget(e.widget)))
        .toList();
    expect(sizes.any((s) => s.width >= 48 && s.height >= 48), isTrue);
  });

  testWidgets('sort chip has >= 48dp touch target', (tester) async {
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

    final sortIcon = find.byIcon(Icons.sort_outlined);
    expect(sortIcon, findsOneWidget);
    // The chip container should be at least 48 tall
    final chip = find
        .ancestor(of: sortIcon, matching: find.byType(InkWell))
        .first;
    final size = tester.getSize(chip);
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets(
    'delete review remove button has >= 48dp touch target and tile has semantics',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        final repo = FakeGallery()
          ..fetch = (_) async => [
            MediaAsset(id: '1', createdAt: DateTime(2026, 1, 1)),
            MediaAsset(id: '2', createdAt: DateTime(2026, 1, 2)),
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
        await tester.tap(find.text('Start reviewing'));
        await tester.pumpAndSettle();
        // mark one for delete
        await tester.tap(find.byTooltip('Delete').first);
        await tester.pumpAndSettle();
        container.read(routerProvider).go('/cleanup/review');
        await tester.pumpAndSettle();

        final removeFinder = find.byTooltip('Keep this item');
        expect(removeFinder, findsOneWidget);
        final size = tester.getSize(removeFinder);
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));

        // semantics for pending tile (tipo, fecha, tamaño)
        expect(find.bySemanticsLabel(RegExp(r'Photo|Video')), findsWidgets);
      } finally {
        semanticsHandle.dispose();
      }
    },
  );

  testWidgets('album cover has semantics label', (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    try {
      final repo = FakeGallery()
        ..fakeAlbums = [
          GalleryAlbum(
            id: 'a1',
            name: 'Camera',
            mediaCount: 2,
            coverMedia: MediaAsset(id: 'p1', createdAt: DateTime(2026, 1, 1)),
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

      final semantics = tester.getSemantics(find.byType(Semantics).first);
      expect(semantics, isNotNull);
      final all = tester
          .binding
          .pipelineOwner // ignore: deprecated_member_use
          .semanticsOwner!
          .rootSemanticsNode!;
      var found = false;
      void visit(SemanticsNode node) {
        final data = node.getSemanticsData();
        if (data.label.contains('Camera')) found = true;
        node.visitChildren((child) {
          visit(child);
          return true;
        });
      }

      visit(all);
      expect(found, isTrue);
    } finally {
      semanticsHandle.dispose();
    }
  });
}
