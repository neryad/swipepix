# Changelog

## Unreleased

### Fixed

- Stopped onboarding demo caption overlapping the card at larger text scaling.
- Clipped start-review button to its rounded shape.
- Used the app font explicitly on themed buttons.
- Improved letterboxed swipe photo background with a subtle accent/surface gradient.
- Improved gallery size badge contrast and access chip wrapping.
- Disabled Android app backup of local session data (`android:allowBackup="false"`).
- Cached size index per album and shared in-flight builds in the gallery repository.
- Paginated album detail by offset with deduplication.
- Next-batch availability in cleanup now depends on the session source.
- Next-batch load errors are surfaced with retry.
- Swipe card now renders a single image.
- Album metadata is loaded in parallel batches.
- Increased touch targets and added semantics for key cleanup/gallery actions.
- Marked gallery photo tiles as semantic buttons for full-screen preview.
- Persisted restore atomically and avoided stray progress writes for missing cleanup sessions.
- Initialized cleanup cached state from decoded sessions.
- Handled large text scaling with clamped app text scaling and resilient cleanup/onboarding layouts.
- Constrained video preview sheet layout and started playback muted with a mute/unmute toggle.
- Improved navigation affordances and empty states (albums See all, onboarding single CTA, delete review affordance, active settings checks, unsupported/empty cleanup states).
- Removed misleading "See all" from quick cleanup.
- Refreshed album providers after managing limited access even when access/count are unchanged.
- Showed permission state instead of album-not-found when album access is unavailable.
- Showed a warning when persistent storage is unavailable and falls back to memory.
- Told the user when nothing was deleted and kept pending items marked.


- Inconsistent persisted sessions are discarded instead of partially loaded.
- loadNextBatch now keeps stored media and progress consistent after loading a new batch.
- Cleanup progress persistence is debounced and flushed on pause/inactive/detached/dispose.


- Migration keeps the legacy session if any write fails.
- After deletion, the stored media list is updated so resuming cleanup does not repeat photos.

- Replaced manual state copies with copyWith in GalleryState and CleanupState; fixed openSettings() losing totalMediaCount and selectSort() discarding failed/busy.
- Added refreshIfChanged (resumed-only refresh when access or media count changes) and guarded it against errors/concurrent loads.
- Stopped invalidating all thumbnails on every refresh; invalidate only on access change.
- Made refresh failures preserve photos, totalMediaCount, hasMore and mark failed.
- Split cleanup session persistence into media and progress keys with legacy migration.
- Fixed CleanupScreen deck crash on viewports shorter than 360 px.
- Fixed pagination offset drift after deletions by paginating on absolute offsets.
- Fixed "Back to library" discarding a marked selection without confirmation.
- Fixed negative saved session index producing an empty cleanup session.
- Fixed stale album metadata after deleting pending photos.
- Fixed swipes overwriting an in-progress restore.

### Added

- Added SwipePix native launcher icons for Android and iOS.
- Added a native launch splash mark and neutral launch background.
- Configured generated launcher icons with `flutter_launcher_icons`, including adaptive Android icons and alpha-stripped iOS icons.
- Configured native launch screens with `flutter_native_splash` for light, dark, and Android 12 in brand colors.
- Added reusable `AppEmptyState` for polished empty/error states.
- Added improved empty states for Gallery, Albums, Album Details, and Pending Deletion Review.
- Added large-library validation guidance to `docs/device-validation.md`.
- Added reviewed-photo delete CTA copy with singular/plural localization.
- Added full-screen photo preview with zoom.
- Added CI workflow running format check, analyze, and tests.

### Changed

- Finalized privacy policy and terms (EN/ES) with controller/contact, backup disclosure, permanent-deletion responsibility, Dominican Republic governing law, and updated legal date.
- Updated legal privacy inventory and release checklist to reflect resolved contact placeholder, backup posture, and governing-law review.
- The cleanup session is now stored in two keys (media list and progress) with automatic migration from the previous format.

- Simplified the delete flow: the Review screen is now the in-app confirmation step, and the red delete button proceeds directly to the system deletion request.
- Updated delete review CTA from generic “Delete selected photos” to “Delete X reviewed photos”.
- Updated app copy, tests, and generated localization files for the simplified delete flow.
- Updated Android launch background resources to use valid drawable XML shapes.
- Updated Album Details navigation to use centralized app routes.
- Enabled stricter analysis options (`strict-casts`, `strict-raw-types`, lint rules).
- Configured Android release signing from `key.properties` when present.
- Refused release bundles when `key.properties` is missing; assembleRelease warns and falls back to debug signing.
- Updated README and changelog for current behavior.

### Removed

- Removed duplicate generated Flutter/iOS files with numbered suffixes that had been accidentally tracked.
- Removed the extra in-app “Delete permanently?” dialog from the reviewed-delete flow.
- Removed unused localization strings and regenerated localizations.
- Removed unused `cupertino_icons` dependency and dead album presentation code.

### Verified

- `flutter analyze` passes with no issues.
- `flutter test` passes.
- `flutter build apk --debug` builds successfully.

### Notes

- Flutter still reports the known `photo_manager` Kotlin Gradle Plugin warning. It does not block the current debug build, but it should be monitored before release.
