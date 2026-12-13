// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'home.dart';
import 'profiles.dart';
import 'settings.dart';
import 'state.dart';
import 'strings.dart';
import 'theme.dart';

class NovraApp extends StatelessWidget {
  const NovraApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: 'Novra',
        debugShowCheckedModeBanner: false,
        theme: novraTheme(Brightness.light),
        darkTheme: novraTheme(Brightness.dark),
        themeMode: state.themeMode,
        // The language the user chose; otherwise the phone's if it is one
        // of the app's, and English if it is not.
        locale: state.language.isEmpty ? null : Locale(state.language),
        supportedLocales: S.locales,
        localeResolutionCallback: (phone, _) => S.resolve(phone),
        localizationsDelegates: S.delegates,
        // The system's navigation bar is drawn over the app's own colour,
        // as on Android 15 and later, and not as a black strip below it.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemBars(Theme.of(context).brightness),
          child: typefaceFor(context, child),
        ),
        home: Shell(state: state),
      ),
    );
  }
}

/// The three places of the app, and the bar that goes between them.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});

  final AppState state;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _place = 0;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_offerLink);
    WidgetsBinding.instance.addObserver(this);
    widget.state.shown(true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerLink());
  }

  @override
  void dispose() {
    widget.state.shown(false);
    WidgetsBinding.instance.removeObserver(this);
    widget.state.removeListener(_offerLink);
    super.dispose();
  }

  /// The app is looked at, or it is not: the state asks the engine for
  /// what changes by itself only while it is.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.state.shown(state == AppLifecycleState.resumed);
  }

  /// A link the app was opened with, or that was shared with it, is shown
  /// to be added, once; and why something shared gave none is said.
  void _offerLink() {
    if (!mounted) return;
    final notice = widget.state.sharedNotice;
    if (notice != null) {
      widget.state.takeSharedNotice();
      final s = S.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(notice == 'no_qr' ? s.noQrInPicture : s.notANovraQr)),
      );
    }
    final link = widget.state.pendingLink;
    if (link == null) return;
    widget.state.takePendingLink();
    // Its length only: a link holds keys.
    debugPrint('novra: a link to add, ${link.length} characters');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _place = 1);
      showImportDialog(context, widget.state, link: link);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final state = widget.state;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: IndexedStack(
        index: _place,
        children: [
          HomeScreen(state: state, onServers: () => setState(() => _place = 1)),
          ProfilesScreen(state: state),
          SettingsScreen(state: state),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: scheme.outlineVariant))),
        child: NavigationBar(
          selectedIndex: _place,
          onDestinationSelected: (i) => setState(() => _place = i),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: s.home),
            NavigationDestination(icon: const Icon(Icons.dns_outlined), selectedIcon: const Icon(Icons.dns), label: s.servers),
            NavigationDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: s.settings),
          ],
        ),
      ),
    );
  }
}

/// How the system's navigation bar is drawn: clear, over the app, its
/// handle or buttons dark on a light app and light on a dark one.
SystemUiOverlayStyle systemBars(Brightness brightness) => SystemUiOverlayStyle(
  systemNavigationBarColor: const Color(0x00000000),
  systemNavigationBarDividerColor: const Color(0x00000000),
  systemNavigationBarIconBrightness: brightness == Brightness.dark ? Brightness.light : Brightness.dark,
  systemNavigationBarContrastEnforced: false,
);
