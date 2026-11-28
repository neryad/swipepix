import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/app/app.dart';
import 'package:swipepix/core/data/local_store.dart';
import 'package:swipepix/features/cleanup/application/cleanup_controller.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/features/onboarding/application/onboarding_controller.dart';
import 'package:swipepix/features/settings/application/preferences.dart';

import 'gallery_controller_test.dart' show FakeGallery;

void main() {
  testWidgets('shows snackbar and keeps pending when delete returns nothing', (
    tester,
  ) async {
    final repo = FakeGallery()..deleteResult = [];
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

    final photos = [MediaAsset(id: 'one', createdAt: DateTime(2026))];
    container.read(cleanupProvider.notifier).start(photos);
    container.read(cleanupProvider.notifier).markForDeletion();

    container.read(routerProvider).go('/cleanup/review');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete 1 reviewed item'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text(
        'Nothing was deleted. The system cancelled or failed; the photos are still marked.',
      ),
      findsOneWidget,
    );
    expect(container.read(cleanupProvider).pendingDeletion, contains('one'));
  });
}
