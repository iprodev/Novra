// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'state.dart';
import 'strings.dart';
import 'theme.dart';

/// What the engine said it did: for finding out why something did not
/// work, and for sending to whoever can tell.
class LogScreen extends StatelessWidget {
  const LogScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        final signal = Signal.of(context);
        final lines = state.log;
        return Scaffold(
          appBar: AppBar(
            title: Text(s.log),
            actions: [
              TextButton(
                onPressed: lines.isEmpty
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: lines.join('\n')));
                        messenger.showSnackBar(SnackBar(content: Text(s.logCopied)));
                      },
                child: Text(s.copyAll),
              ),
            ],
          ),
          body: lines.isEmpty
              ? Padding(padding: const EdgeInsets.all(24), child: Text(s.emptyLog, style: theme.textTheme.bodyMedium))
              // The log is the engine's, in English, whatever the app's
              // language is.
              : Directionality(
                  textDirection: TextDirection.ltr,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: lines.length,
                    itemBuilder: (context, i) {
                      final line = lines[i];
                      final color = switch (line.level) {
                        'ERROR' => signal.failure,
                        'WARN' => signal.progress,
                        _ => theme.colorScheme.onSurface,
                      };
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: '${line.time}  ', style: TextStyle(color: signal.quiet)),
                            TextSpan(text: line.text, style: TextStyle(color: color)),
                          ]),
                          style: theme.textTheme.bodySmall,
                        ),
                      );
                    },
                  ),
                ),
        );
      },
    );
  }
}
