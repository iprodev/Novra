// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/firsts.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

/// Starts the app in Persian.
Future<(FakeControl, AppState)> start(WidgetTester tester, {void Function(FakeControl control)? before}) async {
  tester.view.physicalSize = const Size(1200, 4200);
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
  return (control, state);
}

Future<void> openPage(WidgetTester tester) async {
  await tester.tap(find.text('تنظیمات'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('راه‌ها به سرور نورا'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const ValueKey('firsts')));
  await tester.tap(find.byKey(const ValueKey('firsts')));
  await tester.pumpAndSettle();
  expect(find.byType(FirstsScreen), findsOneWidget);
}

/// Writes into a field, and waits for the engine to have looked at it.
Future<void> write(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(ValueKey(key)), text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the user writes what goes first, and what is wrong is said as it is written', (tester) async {
    final (control, state) = await start(tester, before: (c) => c.settings['ways'] = {'lanes': 3});
    await openPage(tester);
    expect(find.text('همان که سرور می‌دهد'), findsOneWidget);
    await tapKey(tester, 'first-add');
    TextButton save() => tester.widget<TextButton>(find.byKey(const ValueKey('first-save')));
    // One has a name to begin with.
    expect(find.text('شروع ۱'), findsOneWidget);
    await write(tester, 'first-packet-0', '<b 0d0a><q>');
    expect(find.textContaining('نویسه‌ی ۱۰: جزء «\u2068q\u2069» نداریم'), findsOneWidget);
    expect(save().onPressed, isNull);
    await write(tester, 'first-packet-0', ' <b 0d0a0d0a><t><r 24>\n');
    expect(find.textContaining('نویسه‌ی'), findsNothing);
    // A second packet, wrong in its own place; one left empty is none.
    await tapKey(tester, 'first-packet-add');
    await write(tester, 'first-packet-1', '<q>');
    expect(find.descendant(of: find.byKey(const ValueKey('first-packet-1')), matching: find.textContaining('نویسه‌ی ۲')), findsOneWidget);
    await write(tester, 'first-packet-1', '<n>');
    await tapKey(tester, 'first-packet-add');
    expect(find.byKey(const ValueKey('first-packet-add')), findsNothing); // three at most
    await write(tester, 'first-name', 'شبیه DNS ');
    await tapKey(tester, 'first-save');
    expect(control.settings['ways'], {
      'lanes': 3,
      'firsts': [
        {'name': 'شبیه DNS', 'packets': ['<b 0d0a0d0a><t><r 24>', '<n>']},
      ],
    });
    expect(find.text('۲ بسته'), findsOneWidget);
    // Another setting of the ways leaves it as it is.
    await state.setLearn(false);
    expect((control.settings['ways'] as Map)['firsts'], hasLength(1));
    expect((control.settings['ways'] as Map)['learn'], 'off');

    // Saved with nothing in it, it is not taken.
    await tapKey(tester, 'first-add');
    expect(find.text('شروع ۲'), findsOneWidget);
    await tapKey(tester, 'first-save');
    expect(find.textContaining('بسته خالی است'), findsOneWidget);
    expect(find.byType(BeginningScreen), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();

    // Taken away, what the server gives holds again.
    await tapKey(tester, 'first-0');
    await tapKey(tester, 'first-delete');
    expect(state.firsts, isEmpty);
    expect((control.settings['ways'] as Map).containsKey('firsts'), isFalse);
    expect(find.text('همان که سرور می‌دهد'), findsOneWidget);
  });

  testWidgets('ways that nothing is written for are not shown, and keep their places', (tester) async {
    final (control, state) = await start(tester, before: (c) {
      c.profiles.add({
        'id': 'own',
        'name': 'Stockholm',
        'chains': ['relay > quic > direct', 'relay > quic:own > direct', 'relay > tls:whole > direct', 'relay > xhttp:h3-own > direct', 'relay > ssh > direct'],
        'unwritten': [1, 3],
      });
    });
    expect(state.profiles.last.unwritten, {1, 3});
    await tester.tap(find.text('سرورها'));
    await tester.pumpAndSettle();
    expect(find.text('۳ راه'), findsOneWidget);
    Future<void> open() async {
      await tester.longPress(find.text('Stockholm'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('راه‌ها'));
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.byKey(const ValueKey('way-1')), findsNothing);
    expect(find.byKey(const ValueKey('way-3')), findsNothing);
    expect(find.textContaining('۳. SSH'), findsOneWidget);
    // Only those shown are pinged.
    await tapKey(tester, 'ping-ways');
    expect(control.pingAsked!['only'], [0, 2, 4]);
    // SSH, last of the three, is dragged first: the others keep their places.
    await tester.timedDrag(find.byKey(const ValueKey('drag-4')), const Offset(0, -260), const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ذخیره'));
    await tester.pumpAndSettle();
    expect(state.profiles.last.chains.map((c) => c[1]), ['ssh', 'quic:own', 'quic', 'xhttp:h3-own', 'tls:whole']);

    // Once something is written for this network they are there.
    control.profiles.last['unwritten'] = <int>[];
    control.emit({'profile': 'own'});
    await tester.pumpAndSettle();
    expect(find.text('۵ راه'), findsOneWidget);
    await open();
    expect(find.textContaining('QUIC روی UDP (اول متن نوشته‌شده برای این شبکه)'), findsOneWidget);
    expect(find.textContaining('HTTP/3، مثل درخواست‌های وب (اول متن نوشته‌شده برای این شبکه)'), findsOneWidget);
  });
}
