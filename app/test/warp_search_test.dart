// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/models.dart';
import 'package:novra/state.dart';
import 'package:novra/warp_search.dart';

import 'fake_control.dart';

/// Starts the app in Persian and opens the page from the advanced settings.
Future<(FakeControl, AppState)> open(WidgetTester tester, {void Function(FakeControl control)? before}) async {
  tester.view.physicalSize = const Size(780, 4200);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [const Locale('fa', 'IR')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  final control = FakeControl();
  before?.call(control);
  final state = AppState(control);
  await state.load();
  await tester.pumpWidget(NovraApp(state: state));
  await tester.pumpAndSettle();
  await tester.tap(find.text('تنظیمات'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
  await tester.tap(find.text('پیشرفته'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('warp-search')));
  await tester.pumpAndSettle();
  expect(find.byType(WarpSearchScreen), findsOneWidget);
  return (control, state);
}

Finder within(String key, String text) => find.descendant(of: find.byKey(ValueKey(key)), matching: find.textContaining(text));

Future<void> enter(WidgetTester tester, String key, String text) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await type(tester, text);
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).last, text);
  await tester.tap(find.byKey(const ValueKey('edit-save')));
  await tester.pumpAndSettle();
}

/// What a dialog that is open says is wrong, which closes it.
Future<void> wrong(WidgetTester tester, String text, String says) async {
  await type(tester, text);
  expect(find.textContaining(says), findsOneWidget, reason: text);
}

void main() {
  testWidgets('each list is there with what comes with the app', (tester) async {
    await open(tester);
    for (final list in warpLists) {
      expect(within('warp-$list', 'همراه برنامه'), findsOneWidget, reason: list);
      expect(find.byKey(ValueKey('warp-$list-auto')), findsNothing, reason: list);
    }
    // Of a long one its beginning, and how many there are.
    expect(within('warp-http2.ports', '\u2066443\u2069\nهمراه برنامه'), findsOneWidget);
    expect(within('warp-http2.ports', '('), findsNothing);
    expect(within('warp-wireguard.ports', '2408  ·  500'), findsOneWidget);
    expect(within('warp-wireguard.ports', '…\u2069\nهمراه برنامه (۵۴)'), findsOneWidget);
    // Looked at and left as it was, a list stays the app's.
    await tester.tap(find.byKey(const ValueKey('warp-wireguard.ports')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-save')));
    await tester.pumpAndSettle();
    expect(within('warp-wireguard.ports', 'همراه برنامه'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    expect(within('warp-search', 'خودکار'), findsOneWidget);
  });

  testWidgets('the user\'s own take the place of a list, and are taken back', (tester) async {
    final (control, _) = await open(tester);
    await enter(tester, 'warp-http2.addresses', '192.0.2.0/24\n203.0.113.7:8443، 192.0.2.0/24 2001:db8::1');
    await enter(tester, 'warp-http2.ports', '۴۴۳، 8443');
    await enter(tester, 'warp-names', 'https://A.example.test/path\nb.example.test');
    await enter(tester, 'warp-api', 'api.example.test@192.0.2.9');
    await enter(tester, 'warp-fill', 'http://fill.example.test');
    await enter(tester, 'warp-resolvers', '192.0.2.53');
    expect(control.settings['warp'], {
      'names': ['a.example.test', 'b.example.test'],
      'http2': {
        'addresses': ['192.0.2.0/24', '203.0.113.7:8443', '2001:db8::1'],
        'ports': [443, 8443],
      },
      'api': ['api.example.test@192.0.2.9'],
      'resolvers': ['192.0.2.53'],
      'fill': 'http://fill.example.test',
    });
    expect(within('warp-http2.addresses', '192.0.2.0/24  ·  203.0.113.7:8443  ·  …'), findsOneWidget);
    expect(within('warp-http2.addresses', 'خودتان گذاشته‌اید (۳)'), findsOneWidget);
    expect(within('warp-http3.addresses', 'همراه برنامه'), findsOneWidget);

    for (final list in ['http2.addresses', 'names', 'api', 'fill', 'resolvers']) {
      await tester.tap(find.byKey(ValueKey('warp-$list-auto')));
      await tester.pumpAndSettle();
    }
    expect(control.settings['warp'], {
      'http2': {
        'ports': [443, 8443],
      },
    });
    // Emptied, a list is the app's again too.
    await enter(tester, 'warp-http2.ports', '');
    expect(control.settings.containsKey('warp'), isFalse);
    expect(within('warp-http2.ports', 'همراه برنامه'), findsOneWidget);
  });

  testWidgets('what cannot be used is said, and nothing is put', (tester) async {
    final (control, _) = await open(tester);
    for (final (list, texts) in [
      ('http3.addresses', ['a.example.test', '192.0.2.0/33', '192.0.2.1:0', '192.0.2']),
      ('wireguard.ports', ['0', '65536', 'x']),
      ('api', ['https://api.example.test', 'api.example.test@b.example.test', 'api']),
      ('resolvers', ['192.0.2.0/24', '192.0.2.1:53']),
      ('fill', ['fill.example.test', 'http://fill.example.test/?bytes=1', 'ftp://fill.example.test']),
    ]) {
      await tester.tap(find.byKey(ValueKey('warp-$list')));
      await tester.pumpAndSettle();
      for (final text in texts) {
        await wrong(tester, text, 'این‌جا به کار نمی‌آید');
      }
      await tester.tap(find.text('انصراف'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('warp-names')));
    await tester.pumpAndSettle();
    await wrong(tester, 'name', 'نام یک سایت نیست');
    expect(control.settings.containsKey('warp'), isFalse);
  });

  testWidgets('with an engine that does not say what holds, the user\'s own are still set', (tester) async {
    final (control, _) = await open(tester, before: (control) => control.warpUnasked = true);
    await enter(tester, 'warp-names', 'c.example.test');
    expect(control.settings['warp'], {
      'names': ['c.example.test'],
    });
    expect(within('warp-names', 'خودتان گذاشته‌اید'), findsOneWidget);
  });
}
