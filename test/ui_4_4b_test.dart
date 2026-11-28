import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:swipepix/features/gallery/application/gallery_controller.dart';
import 'package:swipepix/features/gallery/domain/gallery_repository.dart';
import 'package:swipepix/features/gallery/presentation/media_video_preview.dart';
import 'package:swipepix/l10n/app_localizations.dart';

void main() {
  testWidgets('video sheet at 800x300 has no overflow', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [mediaFileProvider.overrideWith((ref, id) async => null)],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: SizedBox(
              width: 800,
              height: 300,
              child: MediaVideoPreviewSheet(
                media: MediaAsset(
                  id: 'v1',
                  createdAt: DateTime(2026),
                  mediaType: MediaType.video,
                  duration: const Duration(seconds: 5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
