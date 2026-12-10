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
  static const kaghaz = Color(0xFFF6F7FB); // the page, by day
  static const shab = Color(0xFF0E1433); // the page, by night
}

/// The colours that mean something about the connection.
class Signal extends ThemeExtension<Signal> {
  const Signal({
    required this.connected,
    required this.progress,
    required this.failure,
    required this.quiet,
  });

  final Color connected;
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
  final scheme = dark
      ? const ColorScheme.dark(
          primary: Color(0xFFAEBBFF),
          onPrimary: Palette.shab,
          secondary: Color(0xFF4FD1CB),
          onSecondary: Palette.shab,
          // What is merely chosen or secondary is in the ink's family:
          // turquoise is kept for "connected".
          secondaryContainer: Color(0xFF2A3570),
          onSecondaryContainer: Color(0xFFE9ECFA),
          surface: Palette.shab,
          onSurface: Color(0xFFE9ECFA),
          surfaceContainerHighest: Color(0xFF1B2452),
          surfaceContainer: Color(0xFF161D45),
          outline: Color(0xFF5A659C),
          outlineVariant: Color(0xFF2A3468),
          error: Color(0xFFFF8A80),
        )
      : const ColorScheme.light(
          primary: Palette.lajvard,
          onPrimary: Colors.white,
          secondary: Palette.firoozeh,
          onSecondary: Colors.white,
          secondaryContainer: Color(0xFFDDE2F6),
          onSecondaryContainer: Palette.lajvard,
          surface: Palette.kaghaz,
          onSurface: Color(0xFF141A3D),
          surfaceContainerHighest: Color(0xFFE4E8F5),
          surfaceContainer: Color(0xFFECEFF8),
          outline: Color(0xFF7C86B5),
          outlineVariant: Color(0xFFCBD1E8),
          error: Palette.anar,
        );
  final signal = dark
      ? const Signal(
          connected: Color(0xFF4FD1CB),
          progress: Color(0xFFF2BE4A),
          failure: Color(0xFFFF8A80),
          quiet: Color(0xFF5A659C),
        )
      : const Signal(
          connected: Palette.firoozeh,
          progress: Palette.zaferan,
          failure: Palette.anar,
          quiet: Color(0xFFA9B1D3),
        );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: font,
    scaffoldBackgroundColor: scheme.surface,
    extensions: [signal],
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      // The state of the connection: the largest words in the app.
      displaySmall: base.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700, fontSize: 34, height: 1.25),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 15, height: 1.6),
      bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 13, height: 1.6),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: TextStyle(fontFamily: font, fontSize: 17, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        textStyle: TextStyle(fontFamily: font, fontSize: 15, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.surfaceContainerHighest,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: font,
          fontSize: 12.5,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? scheme.primary : scheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}

/// The app as its language draws it: with the system's typeface for the
/// languages Vazirmatn has no letters for.
Widget typefaceFor(BuildContext context, Widget? child) {
  final code = Localizations.localeOf(context).languageCode;
  if (S.ownTypeface(code)) return child ?? const SizedBox.shrink();
  return Theme(data: novraTheme(Theme.of(context).brightness, ownTypeface: false), child: child ?? const SizedBox.shrink());
}
