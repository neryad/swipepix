import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design_system.dart';
import '../../../l10n/app_localizations.dart';
import '../application/gallery_controller.dart';
import '../domain/gallery_repository.dart';

Future<void> showMediaPhotoPreview(
  BuildContext context,
  MediaAsset media,
) async {
  if (media.isVideo) return;
  await showDialog<void>(
    context: context,
    useSafeArea: false,
    barrierColor: Colors.black,
    builder: (_) => MediaPhotoPreviewDialog(media: media),
  );
}

class MediaPhotoPreviewDialog extends ConsumerWidget {
  const MediaPhotoPreviewDialog({super.key, required this.media});

  final MediaAsset media;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final preview = ref.watch(mediaPreviewProvider(media.id));
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            preview.when(
              data: (bytes) => bytes == null
                  ? _PhotoMessage(text: l.thumbnailError)
                  : InteractiveViewer(
                      minScale: 1,
                      maxScale: 5,
                      child: Center(
                        child: Image.memory(
                          bytes,
                          fit: BoxFit.contain,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
              error: (_, _) => _PhotoMessage(text: l.thumbnailError),
              loading: () => const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
            Positioned(
              top: SwipeSpacing.sm,
              right: SwipeSpacing.sm,
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                tooltip: l.close,
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black.withValues(alpha: 0.45),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoMessage extends StatelessWidget {
  const _PhotoMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(SwipeSpacing.lg),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white),
      ),
    ),
  );
}
