// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'home.dart';
import 'log.dart';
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
        // The language the user chose; otherwise the phone's if it is one
        // of the app's, and Persian if it is not.
        locale: state.language.isEmpty ? null : Locale(state.language),
        supportedLocales: S.locales,
        localeResolutionCallback: (phone, supported) =>
            supported.firstWhere((l) => l.languageCode == phone?.languageCode, orElse: () => supported.first),
        localizationsDelegates: const [S.delegate, ...GlobalMaterialLocalizations.delegates],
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
    return Scaffold(
      body: IndexedStack(
        index: _place,
        children: [
          HomeScreen(
            state: state,
            onProfiles: () => setState(() => _place = 1),
            onLog: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LogScreen(state: state))),
          ),
          ProfilesScreen(state: state),
          SettingsScreen(state: state),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _place,
        onDestinationSelected: (i) => setState(() => _place = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.route_outlined), selectedIcon: const Icon(Icons.route), label: s.home),
          NavigationDestination(icon: const Icon(Icons.vpn_key_outlined), selectedIcon: const Icon(Icons.vpn_key), label: s.profiles),
          NavigationDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: s.settings),
        ],
      ),
    );
  }
}
