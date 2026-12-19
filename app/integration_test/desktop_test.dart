// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';

import 'package:material_ui/material_ui.dart' show SelectableText, Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:novra/main.dart' as app;

/// The app on macOS or Windows, driven as its user drives it, against the
/// engine the installer made the system's service (scripts/desktop-e2e.sh
/// sets up the engine, a server and a profile whose rules refuse one
/// destination).
///
/// NOVRA_E2E_ASK is a command that prints what that destination answers
/// this computer: it answers while nothing carries this computer's
/// traffic, and not once the tunnel device does, as the rules refuse it.
/// NOVRA_E2E_PROXY prints "on" while the system's proxy is on and points at
/// the app's, "off" otherwise.
const ask = String.fromEnvironment('NOVRA_E2E_ASK');
const proxy = String.fromEnvironment('NOVRA_E2E_PROXY');

Future<String> run(String command) async {
  final result = Platform.isWindows ? await Process.run('cmd', ['/c', command]) : await Process.run('sh', ['-c', command]);
  return '${result.stdout}'.trim();
}

/// Lets the app run until what is looked for is on the screen.
Future<void> until(WidgetTester tester, Finder finder, {Duration within = const Duration(seconds: 90)}) async {
  final deadline = DateTime.now().add(within);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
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

/// Waits until a command prints what is wanted, or says what it printed.
Future<void> printsSoon(String command, bool Function(String) wanted, String reason) async {
  var got = '';
  for (var i = 0; i < 30; i++) {
    got = await run(command);
    if (wanted(got)) return;
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  fail('$reason: $command printed "$got"');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('connects through the system\'s engine in both modes, and disconnects', (tester) async {
    expect(ask, isNotEmpty, reason: 'NOVRA_E2E_ASK says how to ask the destination');
    expect(proxy, isNotEmpty, reason: 'NOVRA_E2E_PROXY says how to read the system\'s proxy');
    final before = await run(ask);
    expect(before, isNot(anyOf('', '000')), reason: 'before connecting, the destination answers');
    expect(await run(proxy), 'off', reason: 'before connecting, the system\'s proxy is not the app\'s');

    app.main(const []);
    await until(tester, find.text('Not connected'));

    // The VPN mode: every program's traffic goes into the device.
    await tester.tap(find.text('Settings'));
    await until(tester, find.text('Connection mode'));
    await tester.tap(find.text('Connection mode'));
    await until(tester, find.text('Every program on the computer goes through the tunnel.'));
    await tester.tap(find.text('VPN').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await until(tester, find.text('Not connected'));
    await tester.tap(find.text('Connect'));
    await until(tester, find.text('Connected'));
    await printsSoon(ask, (got) => got == '' || got == '000', 'connected in the VPN mode, the rules refuse the destination');
    await tester.tap(find.text('Connected'));
    await until(tester, find.text('Not connected'));
    await printsSoon(ask, (got) => got == before, 'disconnected, the destination answers again');

    // The proxy mode: the system's proxy points at the engine.
    await tester.tap(find.text('Settings'));
    await until(tester, find.text('Connection mode'));
    await tester.tap(find.text('Connection mode'));
    await until(tester, find.text('Proxy'));
    await tester.tap(find.text('Proxy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await until(tester, find.text('Not connected'));
    await tester.tap(find.text('Connect'));
    await until(tester, find.text('Connected'));
    await printsSoon(proxy, (got) => got == 'on', 'connected in the proxy mode, the system\'s proxy points at the engine');
    await tester.tap(find.text('Connected'));
    await until(tester, find.text('Not connected'));
    await printsSoon(proxy, (got) => got == 'off', 'disconnected, the system\'s proxy is as it was');
  });
}
