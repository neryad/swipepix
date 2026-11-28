// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'SwipePix';

  @override
  String get welcome => 'Make room for what matters';

  @override
  String get intro =>
      'Start by connecting your library. Your photos and videos stay on your device; SwipePix never uploads them.';

  @override
  String get safety =>
      'You stay in control. Swiping only marks items. Deleting requires a separate review and confirmation.';

  @override
  String get connect => 'Explore my library';

  @override
  String get gallery => 'Your library';

  @override
  String get recentPhotos => 'Recent media';

  @override
  String photoSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No media yet',
    );
    return '$_temp0';
  }

  @override
  String get permissionIntro =>
      'Allow access to view your library. You can share only the photos and videos you choose.';

  @override
  String get allow => 'Allow photo and video access';

  @override
  String get settings => 'Settings';

  @override
  String get openSettings => 'Open device settings';

  @override
  String get limited => 'Only selected photos and videos';

  @override
  String get authorized => 'Full photo and video access';

  @override
  String get denied =>
      'Photo and video access is denied. You can try again or change it in device settings.';

  @override
  String get restricted =>
      'Photo and video access is restricted by this device.';

  @override
  String get unsupported =>
      'Open SwipePix on Android or iOS to access your library.';

  @override
  String get manage => 'Change selected media';

  @override
  String get empty =>
      'No accessible photos or videos. If access is limited, try selecting more media.';

  @override
  String get error =>
      'Could not load your library. Check access and try again.';

  @override
  String get retry => 'Try again';

  @override
  String get refresh => 'Refresh library';

  @override
  String get more => 'Load more media';

  @override
  String get loadingMorePhotos => 'Loading more media…';

  @override
  String get language => 'Language';

  @override
  String get system => 'System default';

  @override
  String get theme => 'Appearance';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get thumbnailError => 'Preview unavailable';

  @override
  String get photo => 'Photo';

  @override
  String get startCleanup => 'Start reviewing';

  @override
  String get quickCleanup => 'Quick cleanup';

  @override
  String get allPhotos => 'All media';

  @override
  String get largePhotos => 'Large files';

  @override
  String get oldestPhotos => 'Oldest';

  @override
  String get albums => 'Albums';

  @override
  String get chooseWhatToClean => 'Choose what to clean';

  @override
  String get seeAll => 'See all';

  @override
  String albumPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get noAlbums => 'Albums will appear here when the device shares them.';

  @override
  String get albumNotFound => 'This album is no longer available.';

  @override
  String get startAlbumCleanup => 'Start cleanup in this album';

  @override
  String reviewedShort(int current, int total) {
    return '$current of $total reviewed';
  }

  @override
  String get cleanupTitle => 'Review media';

  @override
  String get swipeHint => 'Swipe left to delete · right to keep';

  @override
  String get mark => 'Mark';

  @override
  String get keep => 'Keep';

  @override
  String get deleteAction => 'Delete';

  @override
  String get deleteOverlay => 'DELETE';

  @override
  String get keepOverlay => 'KEEP';

  @override
  String photoMetadata(String date, String size) {
    return '$date  •  $size';
  }

  @override
  String get undo => 'Undo';

  @override
  String reviewProgress(int current, int total) {
    return '$current of $total';
  }

  @override
  String cleanupProgressSummary(int reviewed, int remaining, int marked) {
    return 'Reviewed: $reviewed · Remaining: $remaining · Marked: $marked';
  }

  @override
  String markedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count marked',
      one: '1 marked',
      zero: 'None marked',
    );
    return '$_temp0';
  }

  @override
  String get reviewMarked => 'Review marked items';

  @override
  String get sessionComplete => 'You finished this round';

  @override
  String get sessionCompleteBody =>
      'Review the marked items before deciding whether to delete them.';

  @override
  String get nothingMarked => 'You did not mark anything for deletion.';

  @override
  String get continueNextBatch => 'Continue with the next batch';

  @override
  String get loadingNextBatch => 'Looking for more media…';

  @override
  String get noMorePhotos => 'There are no new items left to review';

  @override
  String get loadNextBatchFailed => 'Could not load more photos. Try again.';

  @override
  String get backToGallery => 'Back to library';

  @override
  String get discardSelectionTitle => 'Discard selection?';

  @override
  String discardSelectionBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You have $count items marked for deletion.',
      one: 'You have 1 item marked for deletion.',
    );
    return '$_temp0';
  }

  @override
  String get reviewSelection => 'Review';

  @override
  String get discardSelection => 'Discard';

  @override
  String get deleteReviewTitle => 'Review before deleting';

  @override
  String get deleteReviewSafety =>
      'These items have not been deleted yet. Remove anything you want to keep.';

  @override
  String get removeFromDelete => 'Keep this item';

  @override
  String deleteReviewedPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count reviewed items',
      one: 'Delete 1 reviewed item',
    );
    return '$_temp0';
  }

  @override
  String get deleting => 'Waiting for system confirmation…';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String deleteSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items were deleted',
      one: '1 item was deleted',
    );
    return '$_temp0.';
  }

  @override
  String get deletePartial =>
      'Some items were not deleted or confirmation was canceled. They remain in the list.';

  @override
  String get previewUnavailable => 'This item could not be loaded.';

  @override
  String get sortBy => 'Sort by';

  @override
  String get newestFirst => 'Newest first';

  @override
  String get oldestFirst => 'Oldest first';

  @override
  String get largestFirst => 'Largest first';

  @override
  String get calculatingSizes => 'Calculating library sizes…';

  @override
  String get continueCleanup => 'Continue cleanup';

  @override
  String get sessionUnavailable =>
      'Could not restore the session. Check library access.';

  @override
  String get startNewCleanup => 'Start a new cleanup';

  @override
  String get replaceSessionTitle => 'Replace the saved session?';

  @override
  String get replaceSessionBody =>
      'Progress and marked items from the previous session will be lost. Nothing will be deleted.';

  @override
  String get viewIntroduction => 'View introduction';

  @override
  String get youWillFree => 'You\'ll free approximately:';

  @override
  String get about => 'About';

  @override
  String get version => 'Version';

  @override
  String get swipeToOrganize => 'Swipe to organize';

  @override
  String get skip => 'Skip';

  @override
  String get aboutSwipePix => 'About SwipePix';

  @override
  String get aboutSwipePixBody =>
      'SwipePix helps you review your photo and video library quickly and safely. Media stays on your device, and swiping only marks items for review. Nothing is deleted until you confirm it.';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get privacyPolicyBody =>
      'SwipePix is designed as a local photo and video review tool. The app requests access to your media library only to show photos and videos, create review sessions, calculate file-size metadata when available, and ask the device operating system to delete selected items after you confirm.\n\nPhotos and videos are not uploaded by SwipePix. SwipePix does not sell or share your photos or videos. SwipePix does not use advertising SDKs, analytics SDKs, tracking pixels, crash-reporting SDKs, accounts, or cloud storage in the current production app.\n\nData stored on this device may include your language, appearance, sort preference, onboarding state, cleanup-session progress, media identifiers needed to resume a session, and limited metadata such as dates, durations, or file sizes. This data is stored locally through the device app storage and is used only for app functionality.\n\nPlatform services may process your media library permission, selected-media access, and deletion confirmation according to Apple or Google/Android system behavior. If your device uses services such as iCloud Photos or Google Photos, those services are controlled by the device/account provider, not by SwipePix.\n\nSwipePix does not knowingly collect personal information from children and is not directed to children.\n\nBackups. If you use device backups (for example iCloud or Google backups), the operating system may include this app\'s local data in them. That is controlled by the platform and your account settings, not by SwipePix. Your photos and videos are never part of any SwipePix upload.\n\nPrivacy choices: you can revoke or limit media access in the device settings. You can remove local app data by deleting the app from your device. If the app later adds analytics, accounts, cloud sync, ads, payments, or any off-device processing, this policy and the store privacy disclosures must be updated before release.\n\nController and contact. SwipePix is published by Dayern Gomez (operating under the brand Neryad), Dominican Republic. For privacy questions or requests, write to neryadg@gmail.com. Because SwipePix does not collect your personal data on any server, there is no developer-held data to access, correct, or delete. This policy is intended to be consistent with Dominican Law No. 172-13 on personal data protection and with the store privacy requirements.';

  @override
  String get termsConditions => 'Terms & Conditions';

  @override
  String get termsConditionsBody =>
      'These Terms govern your use of SwipePix. If you do not agree, do not use the app.\n\nService. SwipePix helps you review photos and videos on your own device. Swiping left only marks an item for deletion review. Items are not deleted until you review the marked items and ask the device operating system to delete them. The system may show an additional confirmation.\n\nYour responsibility and permanent deletion. Deleting photos or videos through SwipePix asks your device to remove them, and this may be permanent. Depending on your device, items may or may not go to a recently-deleted folder, and recovery is not guaranteed. You are responsible for deciding what to keep or delete and for keeping backups of anything important before using cleanup features. Always review the marked items before confirming.\n\nNo professional advice. SwipePix is provided as a utility tool and does not provide legal, storage-management, archival, security, or professional advice.\n\nAcceptable use. You may use SwipePix only for lawful purposes and only with photos and videos you have the right to access and manage. You may not attempt to reverse engineer, abuse, disrupt, or misuse the app or related services.\n\nPrivacy. The Privacy Policy explains what data is processed and stored. In the current production app, SwipePix is intended to process photos and videos locally and not upload, sell, or share them.\n\nDisclaimer. SwipePix is provided “as is” and “as available,” without warranties of any kind to the fullest extent permitted by law. We do not warrant that the app will be uninterrupted, error-free, or compatible with every device, library configuration, or operating-system version.\n\nLimitation of liability. To the fullest extent permitted by law, SwipePix and its developer will not be liable for indirect, incidental, special, consequential, exemplary, or punitive damages, or for lost data, lost media, lost profits, or business interruption arising from or related to your use of the app.\n\nGoverning law. These Terms are governed by the laws of the Dominican Republic. Any dispute will be submitted to the competent courts of Santo Domingo, without prejudice to any consumer rights that cannot be waived under the law of your country.\n\nChanges. We may update these Terms. When we do, the \"Last updated\" date changes and the new version is available in the app and on our public Terms page. Continuing to use SwipePix after a change means you accept it.\n\nContact. Dayern Gomez (brand: Neryad), neryadg@gmail.com.';

  @override
  String get legalUpdated => 'Last updated: November 28, 2026';

  @override
  String get video => 'Video';

  @override
  String get media => 'Media';

  @override
  String get videoPreviewTitle => 'Video preview';

  @override
  String get loadingVideo => 'Loading video…';

  @override
  String get videoPreviewUnavailable => 'This video could not be played.';

  @override
  String get emptyCleanupSessionTitle => 'No cleanup session';

  @override
  String get emptyCleanupSessionBody =>
      'Start a cleanup from your library to review photos and videos.';

  @override
  String get muteVideo => 'Mute';

  @override
  String get unmuteVideo => 'Unmute';

  @override
  String get storageDegradedWarning =>
      'Your preferences and session can\'t be saved on this device.';

  @override
  String get nothingWasDeleted =>
      'Nothing was deleted. The system cancelled or failed; the photos are still marked.';
}
