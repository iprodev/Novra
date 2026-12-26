// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/control.dart';
import 'package:novra/platform.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

/// A newer version of the app, told of on the home page: asked for once a day while a
/// connection is on the screen, and with not a word where there is no answer.
void main() {
  late FakeControl control;
  late AppState state;
  late DateTime now;
  final card = find.byKey(const ValueKey('news'));
  int asked() => control.calls.where((c) => c == 'releases.latest').length;

  Future<void> open(WidgetTester tester, {void Function(FakeControl)? before, String language = 'fa'}) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360 by 780
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localesTestValue = [Locale(language)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final was = onDesktop;
    onDesktop = false;
    addTearDown(() => onDesktop = was);
    state = AppState(control)..clock = () => now;
    before?.call(control);
    await state.load();
    await tester.pumpWidget(NovraApp(state: state));
    await tester.pumpAndSettle();
  }

  /// Lets so much time pass, for the app and for its clock.
  Future<void> later(WidgetTester tester, Duration d) async {
    now = now.add(d);
    await tester.pump(d);
    await tester.pumpAndSettle();
  }

  Future<void> connect(WidgetTester tester) async {
    await state.importLink('novra://first');
    control.setState('connected', chain: 'relay > tls > direct');
    // The engine says since when by the clock of the test.
    control.status['since'] = now.toIso8601String();
    control.emit({'status': control.status});
    await tester.pumpAndSettle();
  }

  setUp(() {
    control = FakeControl()..latestRelease = 'v1.3.0'; // this one is 1.2.3
    now = DateTime.now();
  });

  testWidgets('it is asked for a moment after connecting, told of, and got', (tester) async {
    await open(tester);
    await later(tester, const Duration(minutes: 5));
    expect(asked(), 0, reason: 'nothing is connected');
    await connect(tester);
    expect(asked(), 0, reason: 'the first seconds are the user\'s');
    await later(tester, AppState.newsAfter);
    expect(asked(), 1);
    expect(find.descendant(of: card, matching: find.text('نسخه‌ی 1.3.0 آمده است.')), findsOneWidget);
    await tester.tap(find.descendant(of: card, matching: find.text('دریافت')));
    expect(control.openedUrls, ['https://example.test/Novra-arm64-v8a.apk']);
    // Not connected, there is nothing to get it through.
    control.setState('idle');
    await tester.pumpAndSettle();
    expect(card, findsNothing);
  });

  testWidgets('once a day', (tester) async {
    control.latestRelease = 'v1.2.3';
    await open(tester);
    await connect(tester);
    await later(tester, AppState.newsAfter);
    expect(asked(), 1);
    expect(card, findsNothing, reason: 'it is this one');
    await later(tester, const Duration(hours: 23));
    expect(asked(), 1);
    // Another connection the same day does not ask again.
    control.setState('idle');
    await connect(tester);
    await later(tester, const Duration(minutes: 10));
    expect(asked(), 1);
    control.latestRelease = 'v1.4.0';
    await later(tester, const Duration(hours: 1));
    expect(asked(), 2);
    expect(card, findsOneWidget);
  });

  testWidgets('nor does the app ask again when it is opened again that day; it tells what it knows', (tester) async {
    await open(tester);
    await connect(tester);
    await later(tester, AppState.newsAfter);
    final connected = control.status;
    final prefs = control.prefs;
    await tester.pumpWidget(const SizedBox());
    control = FakeControl()
      ..latestRelease = 'v1.3.0'
      ..status = connected
      ..prefs.addAll(prefs);
    now = now.add(const Duration(hours: 2));
    await open(tester);
    expect(card, findsOneWidget);
    await later(tester, const Duration(hours: 1));
    expect(asked(), 0);
  });

  testWidgets('closed, it is told of no more, but the next one is', (tester) async {
    await open(tester);
    await connect(tester);
    await later(tester, AppState.newsAfter);
    await tester.tap(find.descendant(of: card, matching: find.byTooltip('بستن')));
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    await later(tester, const Duration(days: 1));
    expect(asked(), 2);
    expect(card, findsNothing);
    control.latestRelease = 'v1.4.0';
    await later(tester, const Duration(days: 1));
    expect(asked(), 3);
    expect(find.descendant(of: card, matching: find.text('نسخه‌ی 1.4.0 آمده است.')), findsOneWidget);
  });

  testWidgets('without an answer nothing is said, and it is asked again an hour later at the soonest', (tester) async {
    control = _Unanswered()..latestRelease = 'v1.3.0';
    await open(tester);
    await connect(tester);
    await later(tester, AppState.newsAfter);
    expect(asked(), 1);
    expect(card, findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.textContaining('GitHub'), findsNothing);
    await later(tester, const Duration(minutes: 55));
    control.setState('idle');
    await connect(tester);
    await later(tester, AppState.newsAfter);
    expect(asked(), 1, reason: 'a new connection does not hurry it');
    (control as _Unanswered).answers = true;
    await later(tester, const Duration(minutes: 6));
    expect(asked(), 2);
    expect(card, findsOneWidget);
  });

  testWidgets('a clock put back does not keep it from being asked for', (tester) async {
    control.prefs['news.asked'] = '${now.add(const Duration(days: 400)).millisecondsSinceEpoch}';
    await open(tester);
    await connect(tester);
    await later(tester, AppState.newsAfter);
    expect(asked(), 1);
  });

  for (final code in ['fa', 'en', 'ckb', 'ar', 'tr', 'ru', 'zh']) {
    testWidgets('it fits a small phone in $code', (tester) async {
      control.latestRelease = 'v10.20.30';
      await open(tester, language: code);
      await connect(tester);
      await later(tester, AppState.newsAfter);
      expect(card, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

/// An engine that GitHub does not answer.
class _Unanswered extends FakeControl {
  bool answers = false;

  @override
  Future<Object?> call(String method, [Map<String, Object?>? params]) async {
    if (method == 'releases.latest' && !answers) {
      calls.add(method);
      throw ControlError(ControlError.invalid, 'GitHub could not be asked: timeout');
    }
    return super.call(method, params);
  }
}
