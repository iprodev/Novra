// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';

import 'package:material_ui/material_ui.dart' show Offset, SelectableText, Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:novra/main.dart' as app;

/// The app on macOS or Windows, driven as its user drives it, against the
/// engine the installer made the system's service (scripts/desktop-e2e.sh
/// sets up the engine, a server and a profile whose rules refuse one
/// destination).
///
/// NOVRA_E2E_ASK is a script that prints what that destination answers
/// this computer: it answers while nothing carries this computer's
/// traffic, and not once the tunnel device does, as the rules refuse it.
/// NOVRA_E2E_PROXY is a script that prints "on" while the system's proxy is
/// on and points at the app's, "off" otherwise. Scripts for PowerShell on
/// Windows, for sh elsewhere, so that nothing of them is quoted on the way.
const ask = String.fromEnvironment('NOVRA_E2E_ASK');
const proxy = String.fromEnvironment('NOVRA_E2E_PROXY');

Future<String> run(String script) async {
  final result = Platform.isWindows
      ? await Process.run('powershell', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', script])
      : await Process.run('sh', [script]);
  return '${result.stdout}'.trim();
}

/// Chooses a connection mode in Settings and goes back home; the chooser
/// closes by itself unless the mode was already the one chosen.
Future<void> chooseMode(WidgetTester tester, String mode, String says) async {
  await tester.tap(find.text('Settings'));
  await until(tester, find.text('Connection mode'));
  await tester.tap(find.text('Connection mode'));
  await until(tester, find.text(says));
  await tester.tap(find.text(mode).last);
  await tester.pumpAndSettle();
  if (find.text(says).evaluate().isNotEmpty) {
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Home'));
  await until(tester, find.text('Not connected'));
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
    const vpnSays = 'Every program on the computer goes through the tunnel.';
    await chooseMode(tester, 'VPN', vpnSays);
    await tester.tap(find.text('Connect'));
    await until(tester, find.text('Connected'));
    await printsSoon(ask, (got) => got == '' || got == '000', 'connected in the VPN mode, the rules refuse the destination');
    await tester.tap(find.text('Connected'));
    await until(tester, find.text('Not connected'));
    await printsSoon(ask, (got) => got == before, 'disconnected, the destination answers again');

    // The proxy mode: the system's proxy points at the engine.
    await chooseMode(tester, 'Proxy', vpnSays);
    await tester.tap(find.text('Connect'));
    await until(tester, find.text('Connected'));
    await printsSoon(proxy, (got) => got == 'on', 'connected in the proxy mode, the system\'s proxy points at the engine');
    await tester.tap(find.text('Connected'));
    await until(tester, find.text('Not connected'));
    await printsSoon(proxy, (got) => got == 'off', 'disconnected, the system\'s proxy is as it was');
  });
}
