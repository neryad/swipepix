import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/features/gallery/presentation/gallery_screen.dart';
import 'package:swipepix/l10n/app_localizations.dart';

void main() {
  Widget wrap(Widget child, List<dynamic> overrides) {
    // ignore: strict_raw_type
    return ProviderScope(
      overrides: overrides.cast(),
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

  testWidgets('tapping a photo opens full screen viewer', (tester) async {
    final bytes = Uint8List.fromList(List.generate(100, (i) => i % 256));
    await tester.pumpWidget(
      wrap(
        MediaTile(
          photo: MediaAsset(id: 'p1', createdAt: DateTime(2026)),
        ),
        [
          thumbnailProvider.overrideWith((ref, id) async => bytes),
          mediaPreviewProvider.overrideWith((ref, id) async => bytes),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(MediaTile));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
  });

  testWidgets('close button closes full screen viewer', (tester) async {
    final bytes = Uint8List.fromList(List.generate(100, (i) => i % 256));
    await tester.pumpWidget(
      wrap(
        MediaTile(
          photo: MediaAsset(id: 'p1', createdAt: DateTime(2026)),
        ),
        [
          thumbnailProvider.overrideWith((ref, id) async => bytes),
          mediaPreviewProvider.overrideWith((ref, id) async => bytes),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MediaTile));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
  });

  testWidgets('shows error state when preview is null', (tester) async {
    final bytes = Uint8List.fromList(List.generate(100, (i) => i % 256));
    await tester.pumpWidget(
      wrap(
        MediaTile(
          photo: MediaAsset(id: 'p1', createdAt: DateTime(2026)),
        ),
        [
          thumbnailProvider.overrideWith((ref, id) async => bytes),
          mediaPreviewProvider.overrideWith((ref, id) async => null),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MediaTile));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('Preview unavailable'), findsOneWidget);
  });
}
