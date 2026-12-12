// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/models.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

/// How often the stand-in engine was asked for its status.
int asked(FakeControl control) => control.calls.where((method) => method == 'engine.status').length;

/// A stand-in engine with a profile, and the state of an app that has
/// read it.
Future<(FakeControl, AppState)> started() async {
  final control = FakeControl();
  await control.call('profiles.import', {'link': 'novra://home'});
  final state = AppState(control);
  await state.load();
  return (control, state);
}

void main() {
  // The engine tells of its state when the state changes. What it has
  // carried changes without that: on a real phone the app showed nothing
  // sent and nothing received for as long as it was connected.
  testWidgets('what was carried is asked for again while a connection is on the screen', (tester) async {
    final (control, state) = await started();
    state.shown(true);
    await state.connect();
    expect(state.status.state, EngineState.connected);
    expect(state.status.sent, 0);

    control.carry(1536, 5242880);
    await tester.pump(AppState.countsEvery);
    expect(state.status.sent, 1536);
    expect(state.status.received, 5242880);
    expect(state.status.state, EngineState.connected);

    // And again, for as long as it is connected.
    control.carry(4096, 9000000);
    await tester.pump(AppState.countsEvery);
    expect(state.status.sent, 4096);
    expect(state.status.received, 9000000);

    state.dispose();
  });

  testWidgets('the engine is left alone while nobody looks, and asked at once when somebody does', (tester) async {
    final (control, state) = await started();
    state.shown(true);
    await state.connect();
    await tester.pump(AppState.countsEvery);

    state.shown(false);
    final before = asked(control);
    control.carry(1000, 2000);
    await tester.pump(AppState.countsEvery * 10);
    expect(asked(control), before);
    expect(state.status.sent, 0);

    state.shown(true);
    await tester.pump();
    expect(state.status.sent, 1000);
    expect(state.status.received, 2000);

    state.dispose();
  });

  testWidgets('nothing is asked for when nothing is connected', (tester) async {
    final (control, state) = await started();
    state.shown(true);
    final before = asked(control);
    await tester.pump(AppState.countsEvery * 5);
    expect(asked(control), before);

    await state.connect();
    await tester.pump(AppState.countsEvery);
    expect(asked(control), greaterThan(before));

    await state.disconnect();
    expect(state.status.state, EngineState.idle);
    final after = asked(control);
    await tester.pump(AppState.countsEvery * 5);
    expect(asked(control), after);

    state.dispose();
  });

  testWidgets('an answer about counts does not bring back a state that is over', (tester) async {
    final (control, state) = await started();
    state.shown(true);
    await state.connect();
    control.carry(10, 20);
    // The state moves on by an event while the engine, asked a moment
    // before, still answers "connected".
    state.status = const EngineStatus(state: EngineState.reconnecting, profile: 'home');
    await tester.pump(AppState.countsEvery);
    expect(state.status.state, EngineState.reconnecting);
    expect(state.status.sent, 0);

    state.dispose();
  });

  testWidgets('the screen shows what was carried as it grows', (tester) async {
    tester.platformDispatcher.localesTestValue = [const Locale('en')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final (control, state) = await started();
    await tester.pumpWidget(NovraApp(state: state));
    await tester.pumpAndSettle();
    await state.connect();
    await tester.pumpAndSettle();
    // The screen says it is connected, and no more; what was carried is
    // in the details, in powers of 1000 as the account counts.
    expect(find.textContaining('Sent'), findsNothing);
    await tester.tap(find.text('Details and speed test'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sent 0 B'), findsOneWidget);

    control.carry(1536, 5242880);
    await tester.pump(AppState.countsEvery);
    await tester.pump();
    expect(find.textContaining('Sent 1.5 KB'), findsOneWidget);
    expect(find.textContaining('Received 5.2 MB'), findsOneWidget);

    // The screens go, and nothing is left asking: the test would fail
    // here on a timer still running.
    await tester.pumpWidget(const SizedBox());
  });
}
