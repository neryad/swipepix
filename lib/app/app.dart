import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'app_routes.dart';
import 'design_system.dart';
import '../l10n/app_localizations.dart';
import '../features/settings/application/preferences.dart';
import '../features/settings/presentation/legal_info_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/onboarding/presentation/welcome_screen.dart';
import '../features/gallery/presentation/gallery_screen.dart';
import '../features/gallery/presentation/album_screen.dart';
import '../features/cleanup/presentation/cleanup_screen.dart';
import '../features/cleanup/presentation/delete_review_screen.dart';
import '../features/onboarding/application/onboarding_controller.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: ref.read(onboardingProvider)
        ? AppRoutes.gallery
        : AppRoutes.onboardingRoot,
    routes: [
      GoRoute(
        path: AppRoutes.onboardingRoot,
        builder: (_, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.gallery,
        builder: (_, _) => const GalleryScreen(),
      ),
      GoRoute(path: AppRoutes.albums, builder: (_, _) => const AlbumsScreen()),
      GoRoute(
        path: AppRoutes.album,
        builder: (_, state) =>
            AlbumScreen(albumId: state.pathParameters['albumId']!),
      ),
      GoRoute(
        path: AppRoutes.cleanup,
        pageBuilder: (_, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: const CleanupScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.cleanupReview,
        pageBuilder: (_, state) => CupertinoPage<void>(
          key: state.pageKey,
          child: const DeleteReviewScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, _) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsAbout,
        builder: (_, _) => const AboutSwipePixScreen(),
      ),
      GoRoute(
        path: AppRoutes.settingsPrivacy,
        builder: (_, _) => const LegalInfoScreen(type: LegalInfoType.privacy),
      ),
      GoRoute(
        path: AppRoutes.settingsTerms,
        builder: (_, _) => const LegalInfoScreen(type: LegalInfoType.terms),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class SwipePixApp extends ConsumerWidget {
  const SwipePixApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'SwipePix',
    debugShowCheckedModeBanner: false,
    routerConfig: ref.watch(routerProvider),
    locale: ref.watch(localeProvider),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    themeMode: ref.watch(themeProvider),
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    builder: (context, child) => MediaQuery.withClampedTextScaling(
      minScaleFactor: 1.0,
      maxScaleFactor: 1.3,
      child: child ?? const SizedBox.shrink(),
    ),
  );
  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final palette = SwipePixPalette.fromBrightness(brightness);
    final scheme = ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
      primary: const Color(0xff6366f1),
      secondary: const Color(0xff8b5cf6),
      tertiary: const Color(0xff10b981),
      surface: dark ? const Color(0xff090a0f) : const Color(0xfff8fafc),
      error: palette.delete,
    );
    final textTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    ).textTheme.apply(fontFamily: 'Plus Jakarta Sans');
    final displayTheme = textTheme.copyWith(
      displayLarge: textTheme.displayLarge?.copyWith(
        fontFamily: 'Space Grotesk',
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
      ),
      displayMedium: textTheme.displayMedium?.copyWith(
        fontFamily: 'Space Grotesk',
        fontWeight: FontWeight.w700,
        letterSpacing: -1,
      ),
      headlineLarge: textTheme.headlineLarge?.copyWith(
        fontFamily: 'Space Grotesk',
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
      ),
      headlineMedium: textTheme.headlineMedium?.copyWith(
        fontFamily: 'Space Grotesk',
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
      ),
      headlineSmall: textTheme.headlineSmall?.copyWith(
        fontFamily: 'Space Grotesk',
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        fontFamily: 'Space Grotesk',
        fontWeight: FontWeight.w700,
        letterSpacing: -0.45,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(
        fontFamily: 'Space Grotesk',
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
      ),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: [palette],
      fontFamily: 'Plus Jakarta Sans',
      textTheme: displayTheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 21,
          letterSpacing: -0.4,
          fontFamily: 'Space Grotesk',
          fontWeight: FontWeight.w900,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: dark ? const Color(0xff12141c) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SwipeRadius.card),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: dark
            ? const Color(0xff1e2230)
            : const Color(0xffeef2ff),
        selectedColor: palette.accentLow,
        disabledColor: scheme.surfaceContainerHighest,
        labelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        secondaryLabelStyle: TextStyle(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
        ),
        iconTheme: IconThemeData(color: scheme.onSurface, size: 18),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.42)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SwipeRadius.control),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(46),
          textStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 14,
            fontWeight: FontWeight.w900,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SwipeRadius.control),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(44),
          textStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w800,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SwipeRadius.control),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: dark ? const Color(0xff1e2230) : Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? const Color(0xff12141c) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xff12141c) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SwipeRadius.sheet),
        ),
      ),
    );
  }
}
