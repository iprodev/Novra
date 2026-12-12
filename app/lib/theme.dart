// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'strings.dart';

/// The palette. The names are the things the colours are taken from: the
/// blue and the turquoise of glazed tiles, saffron, pomegranate.
abstract final class Palette {
  static const lajvard = Color(0xFF1E2F7A); // ink, and what can be pressed
  static const firoozeh = Color(0xFF12A5A0); // connected
  static const zaferan = Color(0xFFE3A21A); // on its way
  static const anar = Color(0xFFB5312C); // did not work
  static const kaghaz = Color(0xFFF5F7FB); // the page, by day
  static const shab = Color(0xFF0E1430); // the page, by night
}

/// The colours that mean something about the connection.
class Signal extends ThemeExtension<Signal> {
  const Signal({
    required this.connected,
    required this.connectedText,
    required this.halo,
    required this.face,
    required this.progress,
    required this.failure,
    required this.quiet,
  });

  /// The ring of a connection that is up.
  final Color connected;

  /// Words that say it is up, which have to be read as well as seen.
  final Color connectedText;

  /// The light around the ring while it is up.
  final Color halo;

  /// The face of the ring, the button itself.
  final Color face;
  final Color progress;
  final Color failure;

  /// For what is there but not the point: a rail nothing runs on, a time.
  final Color quiet;

  static Signal of(BuildContext context) => Theme.of(context).extension<Signal>()!;

  @override
  Signal copyWith() => this;

  @override
  Signal lerp(Signal? other, double t) => other == null
      ? this
      : Signal(
          connected: Color.lerp(connected, other.connected, t)!,
          connectedText: Color.lerp(connectedText, other.connectedText, t)!,
          halo: Color.lerp(halo, other.halo, t)!,
          face: Color.lerp(face, other.face, t)!,
          progress: Color.lerp(progress, other.progress, t)!,
          failure: Color.lerp(failure, other.failure, t)!,
          quiet: Color.lerp(quiet, other.quiet, t)!,
        );
}

ThemeData novraTheme(Brightness brightness, {bool ownTypeface = true}) {
  // Vazirmatn draws Persian, Arabic and Latin; Chinese and Cyrillic are
  // drawn with the system's typeface, whole, rather than letter by letter
  // where Vazirmatn has none.
  final font = ownTypeface ? 'Vazirmatn' : null;
  final dark = brightness == Brightness.dark;
  // By day the page is paper and what can be pressed is lajvard; by night
  // the page is the night's blue and turquoise is what can be pressed.
  final scheme = dark
      ? const ColorScheme.dark(
          primary: Color(0xFF4FD6CE),
          onPrimary: Palette.shab,
          secondary: Palette.firoozeh,
          onSecondary: Palette.shab,
          secondaryContainer: Color(0xFF212A55),
          onSecondaryContainer: Color(0xFFEEF1FB),
          surface: Palette.shab,
          onSurface: Color(0xFFEEF1FB),
          onSurfaceVariant: Color(0xFFA9B2D6),
          surfaceContainerLowest: Color(0xFF182046),
          surfaceContainerLow: Color(0xFF1B244C),
          surfaceContainer: Color(0xFF212A55),
          surfaceContainerHigh: Color(0xFF262F5E),
          surfaceContainerHighest: Color(0xFF2A3463),
          outline: Color(0xFF6B76A8),
          outlineVariant: Color(0xFF262F5E),
          error: Color(0xFFFF8A80),
        )
      : const ColorScheme.light(
          primary: Palette.lajvard,
          onPrimary: Colors.white,
          secondary: Palette.firoozeh,
          onSecondary: Colors.white,
          secondaryContainer: Color(0xFFE6EAF7),
          onSecondaryContainer: Palette.lajvard,
          surface: Palette.kaghaz,
          onSurface: Color(0xFF141B3D),
          onSurfaceVariant: Color(0xFF5B6385),
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: Color(0xFFF7F8FC),
          surfaceContainer: Color(0xFFEEF1F8),
          surfaceContainerHigh: Color(0xFFE6EAF4),
          surfaceContainerHighest: Color(0xFFE1E5F0),
          outline: Color(0xFF8A91AD),
          outlineVariant: Color(0xFFE1E5F0),
          error: Palette.anar,
        );
  final signal = dark
      ? const Signal(
          connected: Palette.firoozeh,
          connectedText: Color(0xFF4FD6CE),
          halo: Color(0x2412A5A0),
          face: Color(0xFF121A3C),
          progress: Color(0xFFF2BE4A),
          failure: Color(0xFFFF8A80),
          quiet: Color(0xFF3A4473),
        )
      : const Signal(
          connected: Palette.firoozeh,
          connectedText: Color(0xFF0A7671),
          halo: Color(0xFFDDF3F1),
          face: Colors.white,
          progress: Palette.zaferan,
          failure: Palette.anar,
          quiet: Color(0xFFB9C0D6),
        );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: font,
    scaffoldBackgroundColor: scheme.surface,
    extensions: [signal],
  );
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      // The state of the connection, in the ring.
      headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, fontSize: 26, height: 1.3),
      titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 15),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 14, height: 1.6),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 12.5, height: 1.6, color: scheme.onSurfaceVariant),
      labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 13, color: scheme.onSurfaceVariant),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: font, fontSize: 24, fontWeight: FontWeight.w800, color: scheme.onSurface),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: TextStyle(fontFamily: font, fontSize: 16, fontWeight: FontWeight.w700),
        shape: pill,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w700),
        side: BorderSide(color: scheme.outlineVariant, width: 1.2),
        shape: pill,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        textStyle: TextStyle(fontFamily: font, fontSize: 14, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.secondaryContainer,
      surfaceTintColor: Colors.transparent,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: font,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: scheme.surfaceContainerLowest, surfaceTintColor: Colors.transparent),
    popupMenuTheme: PopupMenuThemeData(color: scheme.surfaceContainerLowest, surfaceTintColor: Colors.transparent),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: scheme.outlineVariant)),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1, thickness: 1),
  );
}

/// The app as its language draws it: with the system's typeface for the
/// languages Vazirmatn has no letters for.
Widget typefaceFor(BuildContext context, Widget? child) {
  final code = Localizations.localeOf(context).languageCode;
  if (S.ownTypeface(code)) return child ?? const SizedBox.shrink();
  return Theme(data: novraTheme(Theme.of(context).brightness, ownTypeface: false), child: child ?? const SizedBox.shrink());
}
