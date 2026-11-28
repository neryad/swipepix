import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/features/gallery/presentation/gallery_screen.dart';
import 'package:swipepix/l10n/app_localizations.dart';

void main() {
  Widget wrap(Widget child) {
    return ProviderScope(
      overrides: [
        thumbnailProvider.overrideWith(
          (ref, id) async => Uint8List.fromList([1, 2, 3]),
        ),
        mediaPreviewProvider.overrideWith(
          (ref, id) async => Uint8List.fromList([1, 2, 3]),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: Center(child: SizedBox(width: 200, height: 200, child: child)),
        ),
      ),
    );
  }

  testWidgets('photo tile semantics include button flag', (tester) async {
    await tester.pumpWidget(
      wrap(
        MediaTile(
          photo: MediaAsset(id: 'p1', createdAt: DateTime(2026)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final semantics = tester.getSemantics(find.byType(MediaTile));
    expect(semantics.getSemanticsData().flagsCollection.isButton, isTrue);
  });

  testWidgets('video tile semantics include button flag', (tester) async {
    await tester.pumpWidget(
      wrap(
        MediaTile(
          photo: MediaAsset(
            id: 'v1',
            createdAt: DateTime(2026),
            mediaType: MediaType.video,
            duration: const Duration(seconds: 5),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final semantics = tester.getSemantics(find.byType(MediaTile));
    expect(semantics.getSemanticsData().flagsCollection.isButton, isTrue);
  });
}
