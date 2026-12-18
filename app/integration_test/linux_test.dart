// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';

import 'package:material_ui/material_ui.dart' show SelectableText, Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:novra/main.dart' as app;

/// The app on a computer, driven as its user drives it, against the
/// system's engine (scripts/linux-e2e.sh sets up the engine, a server and
/// a destination that only the tunnel reaches). NOVRA_E2E_ASK is a command
/// that prints what the destination answers to this computer.
const ask = String.fromEnvironment('NOVRA_E2E_ASK');

Future<String> asked() async {
  final result = await Process.run('sh', ['-c', ask]);
  return '${result.stdout}'.trim();
}

/// Lets the app run until what is looked for is on the screen.
Future<void> until(WidgetTester tester, Finder finder, {Duration within = const Duration(seconds: 90)}) async {
  final deadline = DateTime.now().add(within);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      // What is on the screen instead, a message of the app's included.
      final shown = [
        for (final text in tester.widgetList<Text>(find.byType(Text))) text.data ?? text.textSpan?.toPlainText() ?? '',
        for (final text in tester.widgetList<SelectableText>(find.byType(SelectableText))) text.data ?? '',
      ];
      fail('not on the screen in time: $finder\non the screen: ${shown.join(' | ')}');
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await tester.pump();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('connects through the system\'s engine, carries, and disconnects', (tester) async {
    expect(ask, isNotEmpty, reason: 'NOVRA_E2E_ASK says how to ask the destination');
    expect(await asked(), isEmpty, reason: 'before connecting, the destination is out of reach');

    app.main(const []);
    await until(tester, find.text('Not connected'));
    await tester.tap(find.text('Connect'));
    await until(tester, find.text('Connected'));

    expect(await asked(), 'novra-linux-page', reason: 'connected, the destination is reached through the tunnel');
    // The details: the way, from this computer, and what was carried,
    // which the screen asks for while it is looked at.
    await tester.tap(find.text('Details and speed test'));
    await until(tester, find.textContaining('Connected over'));
    await until(tester, find.textContaining(RegExp(r'Received [1-9]')));
    // The sheet may be taller than the window: its button is scrolled to.
    await tester.ensureVisible(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // The ring that says it is connected is the button that disconnects.
    await tester.tap(find.text('Connected'));
    await until(tester, find.text('Not connected'));
    expect(await asked(), isEmpty, reason: 'disconnected, the destination is out of reach again');
  });
}
