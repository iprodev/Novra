// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'control.dart';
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
                onPressed: () => chooseLogLevel(context, state),
                child: Text(logLevelNames[state.logLevel] ?? state.logLevel),
              ),
              IconButton(
                key: const ValueKey('copy-log'),
                tooltip: s.copyAll,
                icon: const Icon(Icons.copy_all_outlined),
                onPressed: lines.isEmpty
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: state.logText()));
                        messenger.showSnackBar(SnackBar(content: Text(s.logCopied)));
                      },
              ),
              IconButton(
                key: const ValueKey('save-log'),
                tooltip: s.saveLog,
                icon: const Icon(Icons.save_alt_outlined),
                onPressed: lines.isEmpty
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        try {
                          if (await state.saveLog()) messenger.showSnackBar(SnackBar(content: Text(s.logSaved)));
                        } on Exception catch (e) {
                          messenger.showSnackBar(SnackBar(content: Text(e is ControlError ? e.message : '$e')));
                        }
                      },
              ),
              IconButton(
                key: const ValueKey('clear-log'),
                tooltip: s.clearLog,
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: lines.isEmpty
                    ? null
                    : () {
                        state.clearLog();
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.logCleared)));
                      },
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
                        'DEBUG' => signal.quiet,
                        _ => theme.colorScheme.onSurface,
                      };
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text.rich(
                          TextSpan(children: [
                            TextSpan(text: '${line.time}  ', style: TextStyle(color: signal.quiet)),
                            if (line.level != 'INFO' && line.level.isNotEmpty)
                              TextSpan(text: '${line.level}  ', style: TextStyle(color: color, fontWeight: FontWeight.w600)),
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

/// The levels the engine's log may be kept at, as v2rayNG and Xray name
/// them, the same in every language.
const logLevelNames = {'debug': 'Debug', 'info': 'Info', 'warn': 'Warning', 'error': 'Error', 'none': 'None'};

/// Asks how much the engine is to log.
Future<void> chooseLogLevel(BuildContext context, AppState state) async {
  final s = S.of(context);
  final help = {
    'debug': s.logLevelDebugHelp,
    'info': s.logLevelInfoHelp,
    'warn': s.logLevelWarnHelp,
    'error': s.logLevelErrorHelp,
    'none': s.logLevelNoneHelp,
  };
  final chosen = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(s.logLevel),
      children: [
        RadioGroup<String>(
          groupValue: state.logLevel,
          onChanged: (level) => Navigator.pop(context, level),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final level in logLevelNames.keys)
                RadioListTile<String>(value: level, title: Text(logLevelNames[level]!), subtitle: Text(help[level]!)),
            ],
          ),
        ),
      ],
    ),
  );
  if (chosen != null && chosen != state.logLevel) await state.setLogLevel(chosen);
}
