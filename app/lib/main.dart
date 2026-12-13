// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'control.dart';
import 'platform.dart';
import 'socket_control.dart';
import 'state.dart';
import 'strings.dart';
import 'theme.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (onDesktop) {
    final state = AppState(SocketControl.forThisComputer(args, links: _linksFromOtherStarts()));
    runApp(Starter(state: state));
    return;
  }
  // Drawn from edge to edge, the system's bars over the app, as Android
  // 15 does anyway: on older ones the navigation bar was a black strip.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final state = AppState(PlatformControl());
  try {
    // The engine is in this process: it answers at once.
    await state.load();
  } catch (e) {
    // Without the engine there is nothing to show but why.
    debugPrint('novra: the engine did not answer: $e');
    runApp(_Broken(reason: '$e'));
    return;
  }
  _ready(state);
  runApp(NovraApp(state: state));
}

/// One line in the log, for whoever looks there to see that the screen and
/// the engine found each other.
void _ready(AppState state) {
  debugPrint('novra: ready, ${state.profiles.length} profiles, ${state.status.state.name}, '
      'app ${state.appVersion}, engine ${state.version}');
}

/// The links the app is given when it is started again while it runs: the
/// system hands them to the app that runs (linux/runner), which passes
/// them on here.
Stream<String> _linksFromOtherStarts() {
  final links = StreamController<String>.broadcast();
  const MethodChannel('novra/desktop').setMethodCallHandler((call) async {
    final link = call.arguments;
    if (call.method == 'link' && link is String && link.startsWith('novra://')) {
      links.add(link);
    }
    return null;
  });
  return links.stream;
}

/// On a computer the engine is the system's service, which may not be
/// running yet, or may not answer this user: what is wrong is said, with
/// what would put it right, and the engine is asked again until it
/// answers. Then the app is shown.
class Starter extends StatefulWidget {
  const Starter({super.key, required this.state, this.retryEvery = const Duration(seconds: 3)});

  final AppState state;
  final Duration retryEvery;

  @override
  State<Starter> createState() => _StarterState();
}

class _StarterState extends State<Starter> {
  Object? _error;
  bool _trying = false;
  Timer? _retry;

  @override
  void initState() {
    super.initState();
    _try();
  }

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  Future<void> _try() async {
    if (_trying) return;
    _retry?.cancel();
    setState(() => _trying = true);
    try {
      await widget.state.load();
      _ready(widget.state);
    } catch (e) {
      debugPrint('novra: the engine did not answer: $e');
      if (!mounted) return;
      setState(() => _error = e);
      _retry = Timer(widget.retryEvery, _try);
    } finally {
      if (mounted) setState(() => _trying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    if (state.loaded) return NovraApp(state: state);
    return MaterialApp(
      title: 'Novra',
      debugShowCheckedModeBanner: false,
      theme: novraTheme(Brightness.light),
      darkTheme: novraTheme(Brightness.dark),
      themeMode: state.themeMode,
      locale: state.language.isEmpty ? null : Locale(state.language),
      supportedLocales: S.locales,
      localeResolutionCallback: (system, _) => S.resolve(system),
      localizationsDelegates: S.delegates,
      builder: typefaceFor,
      home: _error == null
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : Waiting(error: _error!, trying: _trying, onTry: _try),
    );
  }
}

/// What is wrong with the engine, and what puts it right.
class Waiting extends StatelessWidget {
  const Waiting({super.key, required this.error, required this.trying, required this.onTry});

  final Object error;
  final bool trying;
  final VoidCallback onTry;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final code = error is ControlError ? (error as ControlError).code : 0;
    final message = error is ControlError ? (error as ControlError).message : '$error';
    final (explanation, command) = switch (code) {
      ControlError.noEngine => (s.noEngine, 'sudo systemctl enable --now novrad'),
      ControlError.notAllowed => (s.notAllowed, _commandIn(message) ?? 'sudo usermod -aG novra "\$USER"'),
      _ => (s.engineError, null),
    };
    final mono = theme.textTheme.bodyMedium?.copyWith(fontFamily: 'monospace');
    return Scaffold(
      appBar: AppBar(title: const Text('Novra')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text(s.waitingTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text(explanation, style: theme.textTheme.bodyLarge),
            if (command != null) ...[
              const SizedBox(height: 12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: Material(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: SelectableText(command, style: mono),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Directionality(
              textDirection: TextDirection.ltr,
              child: SelectableText(message, style: theme.textTheme.bodySmall),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton(onPressed: trying ? null : onTry, child: Text(s.tryAgain)),
            ),
          ],
        ),
      ),
    );
  }

  /// The command the engine said would let this user in.
  static String? _commandIn(String message) {
    final at = message.indexOf('sudo ');
    return at < 0 ? null : message.substring(at).trim();
  }
}

/// Shown when the engine cannot be reached, which should not happen: it
/// says so, and what the engine said.
class _Broken extends StatelessWidget {
  const _Broken({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: novraTheme(Brightness.light),
      darkTheme: novraTheme(Brightness.dark),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Novra', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                const Text('The engine did not start.\nموتور شروع نشد.'),
                const SizedBox(height: 12),
                Text(reason, textDirection: TextDirection.ltr),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
