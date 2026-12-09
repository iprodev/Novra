// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'control.dart';
import 'state.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
  // One line in the phone's log, for whoever looks there to see that the
  // screen and the engine found each other.
  debugPrint('novra: ready, ${state.profiles.length} profiles, ${state.status.state.name}, '
      'app ${state.appVersion}, engine ${state.version}');
  runApp(NovraApp(state: state));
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
