// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/cdn_start.dart';
import 'package:novra/models.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

/// Starts the app in Persian, with a profile whose server has ways through
/// a CDN, whose operator set names for them.
Future<(FakeControl, AppState)> start(WidgetTester tester, {void Function(FakeControl control)? before}) async {
  tester.view.physicalSize = const Size(780, 4400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [const Locale('fa', 'IR')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  final control = FakeControl();
  control.profiles.add({
    'id': 'edge',
    'name': 'Edge',
    'chains': ['relay > cdn:whole > direct', 'relay > cdn:decoy > direct', 'relay > cdn:oob > direct'],
  });
  control.cdnGiven['edge'] = {
    'names': ['a.example.test', 'b.example.test'],
  };
  before?.call(control);
  final state = AppState(control);
  await state.load();
  await tester.pumpWidget(NovraApp(state: state));
  await tester.pumpAndSettle();
  return (control, state);
}

/// Opens the page from the advanced settings.
Future<void> open(WidgetTester tester) async {
  await tester.tap(find.text('تنظیمات'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
  await tester.tap(find.text('پیشرفته'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('cdn-start')));
  await tester.pumpAndSettle();
  expect(find.byType(CdnStartScreen), findsOneWidget);
}

Finder within(String key, String text) => find.descendant(of: find.byKey(ValueKey(key)), matching: find.text(text));

Future<void> enter(WidgetTester tester, String key, String text) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).last, text);
  await tester.tap(find.byKey(const ValueKey('edit-save')));
  await tester.pumpAndSettle();
}

/// The forms as the page has them, in their order, those that are off with
/// a "-".
List<String> forms(WidgetTester tester) {
  final rows = [
    for (final form in helloForms) (tester.getTopLeft(find.byKey(ValueKey('form-$form'))).dy, form),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [
    for (final (_, form) in rows) within('on-$form', 'خاموش').evaluate().isEmpty ? form : '-$form',
  ];
}

void main() {
  testWidgets('what holds is shown with where it comes from', (tester) async {
    final (_, _) = await start(tester);
    await open(tester);
    expect(within('cdn-names', 'a.example.test  ·  b.example.test'), findsOneWidget);
    expect(within('cdn-names', 'از سرور شما'), findsOneWidget);
    expect(within('cdn-ttl', 'برنامه اندازه می‌گیرد'), findsOneWidget);
    expect(within('cdn-ttl', 'همراه برنامه'), findsOneWidget);
    expect(forms(tester), helloForms);
    expect(find.textContaining('همراه برنامه. '), findsOneWidget);
    // Nothing of it is the user's, so nothing is there to be taken back.
    expect(find.text('برگشت به خودکار'), findsNothing);
    expect(find.textContaining('از روی نامشان قطع می‌کند'), findsNothing);
    expect(find.textContaining('از این سیستم'), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    expect(within('cdn-start', 'خودکار'), findsOneWidget);
  });

  testWidgets('a server reached over TLS alone has them too', (tester) async {
    final (control, state) = await start(tester, before: (control) {
      control.profiles
        ..clear()
        ..add({
          'id': 'plain',
          'name': 'Plain',
          'chains': ['relay > quic > direct', 'relay > xhttp:h3 > direct', 'relay > xhttp:plain > direct', 'relay > reality:whole > direct'],
        })
        ..add({
          'id': 'own',
          'name': 'Own',
          'chains': ['relay > quic > direct', 'relay > tls:whole > direct', 'relay > tls:decoy > direct'],
        });
      control.cdnGiven['own'] = {
        'names': ['c.example.test'],
      };
      control.cdnStops = true;
    });
    expect([for (final p in state.profiles) if (AppState.hasNamedWay(p)) p.id], ['own']);
    expect(state.profiles.where(AppState.hasCdnWay), isEmpty);
    await open(tester);
    expect(within('cdn-names', 'c.example.test'), findsOneWidget);
    expect(within('cdn-names', 'از سرور شما'), findsOneWidget);
    expect(find.textContaining('از روی نامشان قطع می‌کند'), findsOneWidget);
    expect(control.calls.where((c) => c.startsWith('cdn.now')), isNotEmpty);
  });

  testWidgets('names of the user\'s own go before the server\'s, and are taken back', (tester) async {
    final (control, state) = await start(tester);
    await state.setCdnAddresses(['192.0.2.80']);
    await open(tester);

    // What is no name is said, and nothing is put.
    await enter(tester, 'cdn-names', 'c.example.test\nnot a name!');
    expect(find.textContaining('نام یک سایت نیست'), findsOneWidget);
    expect(state.cdnNames, isEmpty);
    // An address pasted whole gives its name; a name twice is one.
    await tester.enterText(find.byType(TextField).last, 'https://C.example.test/path?q=1\nd.example.test، c.example.test');
    await tester.tap(find.byKey(const ValueKey('edit-save')));
    await tester.pumpAndSettle();
    expect(control.settings['cdn'], {
      'addresses': ['192.0.2.80'],
      'names': ['c.example.test', 'd.example.test'],
    });
    expect(within('cdn-names', 'c.example.test  ·  d.example.test'), findsOneWidget);
    expect(within('cdn-names', 'خودتان گذاشته‌اید'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cdn-names-auto')));
    await tester.pumpAndSettle();
    expect(control.settings['cdn'], {
      'addresses': ['192.0.2.80'],
    });
    expect(within('cdn-names', 'از سرور شما'), findsOneWidget);
    expect(find.byKey(const ValueKey('cdn-names-auto')), findsNothing);
  });

  testWidgets('how far the other name goes is a number, or measured', (tester) async {
    final (control, state) = await start(tester);
    await open(tester);
    await enter(tester, 'cdn-ttl', '۶۵');
    expect(state.cdnTtl, 0);
    expect(find.byKey(const ValueKey('edit-save')), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '۷');
    await tester.tap(find.byKey(const ValueKey('edit-save')));
    await tester.pumpAndSettle();
    expect(control.settings['cdn'], {'ttl': 7});
    expect(within('cdn-ttl', '۷'), findsOneWidget);
    expect(within('cdn-ttl', 'خودتان گذاشته‌اید'), findsOneWidget);
    // Emptied, it is measured again.
    await enter(tester, 'cdn-ttl', '');
    expect(control.settings.containsKey('cdn'), isFalse);
    expect(within('cdn-ttl', 'برنامه اندازه می‌گیرد'), findsOneWidget);
  });

  testWidgets('where a form in two parts is cut is a number, the server\'s or the user\'s own', (tester) async {
    final (control, state) = await start(tester, before: (control) => control.cdnGiven['edge']!['record'] = 8);
    await open(tester);
    expect(within('cdn-split', 'برش بعد از چند بایت (split): ۲'), findsOneWidget);
    expect(within('cdn-split', 'همراه برنامه'), findsOneWidget);
    expect(within('cdn-record', 'اندازه‌ی رکورد اول (records): ۸'), findsOneWidget);
    expect(within('cdn-record', 'از سرور شما'), findsOneWidget);
    await enter(tester, 'cdn-split', '5');
    expect(state.cdnSplit, 0);
    await tester.enterText(find.byType(TextField).last, '۱');
    await tester.tap(find.byKey(const ValueKey('edit-save')));
    await tester.pumpAndSettle();
    await enter(tester, 'cdn-record', '64');
    expect(control.settings['cdn'], {'split': 1, 'record': 64});
    expect(within('cdn-split', 'برش بعد از چند بایت (split): ۱'), findsOneWidget);
    expect(within('cdn-record', 'خودتان گذاشته‌اید'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cdn-split-auto')));
    await tester.pumpAndSettle();
    await enter(tester, 'cdn-record', '');
    expect(control.settings.containsKey('cdn'), isFalse);
    expect(within('cdn-record', 'از سرور شما'), findsOneWidget);
  });

  testWidgets('forms are turned off and put in another order, and one stays', (tester) async {
    final (control, _) = await start(tester);
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('on-ech')));
    await tester.pumpAndSettle();
    expect(control.settings['cdn'], {
      'forms': ['whole', 'decoy', 'oob', 'split', 'disorder', 'records', 'pieces', 'sni'],
    });
    // Off, it keeps its place, and comes back to it.
    expect(forms(tester), ['whole', 'decoy', 'oob', 'split', 'disorder', 'records', '-ech', 'pieces', 'sni']);

    // The urgent byte dragged above the other name.
    final handle = tester.getCenter(find.byKey(const ValueKey('drag-oob')));
    final gesture = await tester.startGesture(handle, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(0, -12));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(control.settings['cdn'], {
      'forms': ['whole', 'oob', 'decoy', 'split', 'disorder', 'records', 'pieces', 'sni'],
    });
    await tester.tap(find.byKey(const ValueKey('on-ech')));
    await tester.pumpAndSettle();
    expect(control.settings['cdn'], {
      'forms': ['whole', 'oob', 'decoy', 'split', 'disorder', 'records', 'ech', 'pieces', 'sni'],
    });
    for (final form in ['whole', 'oob', 'decoy', 'split', 'disorder', 'records', 'ech', 'pieces', 'sni']) {
      await tester.tap(find.byKey(ValueKey('on-$form')));
      await tester.pumpAndSettle();
    }
    expect(find.text('دست‌کم یک شکل باید روشن بماند.'), findsOneWidget);
    expect(control.settings['cdn'], {
      'forms': ['sni'],
    });
    await tester.tap(find.byKey(const ValueKey('cdn-forms-auto')));
    await tester.pumpAndSettle();
    expect(control.settings.containsKey('cdn'), isFalse);
    expect(forms(tester), helloForms);
  });

  testWidgets('each server has its own, and what the network does is said', (tester) async {
    final (_, _) = await start(tester, before: (control) {
      control.profiles.add({
        'id': 'other',
        'name': 'Other',
        'chains': ['relay > cdn:whole > direct', 'relay > cdn:decoy > direct'],
      });
      control.cdnGiven['other'] = {
        'names': ['z.example.test'],
        'ttl': 9,
        'forms': ['decoy', 'whole'],
      };
      control.cdnStops = true;
    });
    await open(tester);
    expect(find.textContaining('از روی نامشان قطع می‌کند'), findsOneWidget);
    expect(find.textContaining('\u2066a.example.test\u2069'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('cdn-server')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other').last);
    await tester.pumpAndSettle();
    expect(within('cdn-names', 'z.example.test'), findsOneWidget);
    expect(within('cdn-ttl', '۹'), findsOneWidget);
    expect(within('cdn-ttl', 'از سرور شما'), findsOneWidget);
    expect(forms(tester), ['decoy', 'whole', '-oob', '-split', '-disorder', '-records', '-ech', '-pieces', '-sni']);
    expect(find.textContaining('از سرور شما. '), findsOneWidget);
  });

  testWidgets('where no other name can be shown, that is said, and the forms are left', (tester) async {
    final (_, _) = await start(tester, before: (control) => control.cdnDecoys = false);
    await open(tester);
    expect(find.textContaining('نام دیگری نشان داده نمی‌شود'), findsOneWidget);
    expect(find.textContaining('«دو تکه، دومی جلوتر» از این سیستم فرستاده نمی‌شود'), findsOneWidget);
    expect(find.byKey(const ValueKey('cdn-names')), findsNothing);
    expect(find.byKey(const ValueKey('cdn-ttl')), findsNothing);
    expect(forms(tester), helloForms);
  });

  testWidgets('with an engine that does not say what holds, the user\'s own are still set', (tester) async {
    final (control, _) = await start(tester, before: (control) => control.cdnUnasked = true);
    await open(tester);
    await enter(tester, 'cdn-names', 'c.example.test');
    expect(control.settings['cdn'], {
      'names': ['c.example.test'],
    });
    expect(within('cdn-names', 'خودتان گذاشته‌اید'), findsOneWidget);
    expect(within('cdn-split', 'برش بعد از چند بایت (split): خودکار'), findsOneWidget);
    expect(forms(tester), helloForms);
  });
}
