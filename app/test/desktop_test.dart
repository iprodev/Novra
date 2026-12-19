// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:novra/control.dart';
import 'package:novra/main.dart';
import 'package:novra/platform.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

/// An engine that is not there, or does not answer this user, until it
/// is told to.
class AwayControl extends FakeControl {
  ControlError? away;

  @override
  Future<Object?> call(String method, [Map<String, Object?>? params]) {
    final error = away;
    if (error != null) return Future.error(error);
    return super.call(method, params);
  }
}

void main() {
  setUpAll(() => onDesktop = true);

  Future<AwayControl> start(WidgetTester tester, ControlError away) async {
    final control = AwayControl()..away = away;
    control.prefs['language'] = 'en';
    await tester.pumpWidget(Starter(state: AppState(control), retryEvery: const Duration(seconds: 1)));
    await tester.pump();
    await tester.pump();
    return control;
  }

  testWidgets('says the engine is not running, how to start it, and comes in once it runs', (tester) async {
    final control = await start(tester, ControlError(ControlError.noEngine, 'The engine is not running: nothing answers at /run/novra/novrad.sock.'));
    expect(find.text('Waiting for the engine'), findsOneWidget);
    expect(find.text('sudo systemctl enable --now novrad'), findsOneWidget);
    expect(find.textContaining('/run/novra/novrad.sock'), findsOneWidget);

    control.away = null;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();
    expect(find.text('Waiting for the engine'), findsNothing);
    expect(find.text('Not connected'), findsOneWidget);
  });

  testWidgets('says the user is not let in, and the command the engine gave', (tester) async {
    await start(tester, ControlError(ControlError.notAllowed,
        'this engine serves root and the members of the group novra, and ali is not one; to let them in: sudo usermod -aG novra ali'));
    expect(find.text('sudo usermod -aG novra ali'), findsOneWidget);
    expect(find.textContaining('no need to log in again'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
  });

  testWidgets('on a computer the way ends at this computer', (tester) async {
    final control = await start(tester, ControlError(ControlError.noEngine, 'not yet'));
    control.away = null;
    control.profiles.add({'id': 'warp', 'name': 'WARP', 'chains': ['warp-wg > direct']});
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Connect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Details and speed test'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Connected over'), findsOneWidget);
  });

  testWidgets('on a computer there are no apps to choose and no camera to read QR codes with', (tester) async {
    final control = await start(tester, ControlError(ControlError.noEngine, 'not yet'));
    control.away = null;
    control.profiles.add({'id': 'warp', 'name': 'WARP', 'chains': ['warp-wg > direct']});
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Servers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a server'));
    await tester.pumpAndSettle();
    expect(find.text('Paste a link'), findsOneWidget);
    expect(find.text('Scan a QR code'), findsNothing);
    expect(find.text('From a picture'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Routing'));
    await tester.pumpAndSettle();
    expect(find.text('Apps that use Novra'), findsNothing);
    expect(find.text('Rules'), findsOneWidget);
  });

  testWidgets('where the app installs its engine, a button does it, and the app comes in once it answers', (tester) async {
    installsEngine = true;
    addTearDown(() => installsEngine = false);
    final control = await start(tester, ControlError(ControlError.noEngine, 'The engine is not running: nothing answers at /var/run/novra/novrad.sock.'));
    expect(find.text('sudo systemctl enable --now novrad'), findsNothing);
    expect(find.textContaining('asks for the computer\'s password once'), findsOneWidget);
    control.away = null;
    await tester.tap(find.text('Install the engine'));
    await tester.pump();
    expect(control.enginesInstalled, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();
    expect(find.text('Waiting for the engine'), findsNothing);
  });

  test('the VPN mode turns the device on; the proxy mode points the system at the engine, but not while shared', () async {
    systemProxyHere = true;
    addTearDown(() => systemProxyHere = false);
    final control = FakeControl();
    final state = AppState(control);
    await state.load();
    await state.setVpnMode(true);
    expect((control.settings['tun'] as Map)['enabled'], true);
    expect(control.settings.containsKey('system_proxy'), isFalse);
    expect(state.vpnMode, isTrue);

    await state.setVpnMode(false);
    expect((control.settings['tun'] as Map).containsKey('enabled'), isFalse);
    expect(control.settings['system_proxy'], true);
    expect((control.settings['http'] as Map)['listen'], AppState.systemProxyListen);

    await state.setSharing(true);
    expect(control.settings.containsKey('system_proxy'), isFalse);
    await state.setSharing(false);
    expect(control.settings['system_proxy'], true);
    expect((control.settings['http'] as Map)['listen'], AppState.systemProxyListen);

    // Where the system has no proxy settings, the mode is the proxy alone.
    systemProxyHere = false;
    await state.setVpnMode(true);
    await state.setVpnMode(false);
    expect(control.settings.containsKey('system_proxy'), isTrue, reason: 'left as it was');
  });
}
