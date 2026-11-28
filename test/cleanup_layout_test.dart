import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/app/app.dart';
import 'package:swipepix/features/cleanup/application/cleanup_controller.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/features/settings/application/preferences.dart';

import 'gallery_controller_test.dart' show FakeGallery;

void main() {
  testWidgets('cleanup deck builds on short landscape viewports', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = FakeGallery();
    final container = ProviderContainer(
      overrides: [galleryRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).select(const Locale('en'));
    container.read(cleanupProvider.notifier).start([
      MediaAsset(id: 'one', createdAt: DateTime(2026, 1, 1)),
    ]);
    container.read(routerProvider).go('/cleanup');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SwipePixApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
