// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:novra/app.dart';
import 'package:novra/cdn.dart';
import 'package:novra/state.dart';

import 'fake_control.dart';

/// Starts the app in Persian, with a profile whose server has a way
/// through a CDN.
Future<(FakeControl, AppState)> start(WidgetTester tester) async {
  tester.platformDispatcher.localesTestValue = [const Locale('fa', 'IR')];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  final control = FakeControl();
  control.profiles.add({
    'id': 'edge',
    'name': 'Edge',
    'chains': ['relay > tls:whole > direct', 'relay > cdn:whole > direct'],
  });
  final state = AppState(control);
  await state.load();
  await tester.pumpWidget(NovraApp(state: state));
  await tester.pumpAndSettle();
  return (control, state);
}

/// Opens the clean IPs, from the advanced settings.
Future<void> openCleanIps(WidgetTester tester) async {
  await tester.tap(find.text('تنظیمات'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(find.text('پیشرفته'), 300);
  await tester.tap(find.text('پیشرفته'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('clean-ips')));
  await tester.pumpAndSettle();
  expect(find.byType(CdnScreen), findsOneWidget);
}

void main() {
  test('an address of a CDN is an IP, alone or with a port', () {
    for (final good in ['104.16.0.1', '172.64.3.4:2053', '2606:4700::1', '[2606:4700::1]:8443']) {
      expect(isCdnAddress(good), isTrue, reason: good);
    }
    for (final bad in ['cdn.example.org', '104.16.0.1:0', '104.16.0.1:70000', '104.16.0', '[2606:4700::1]', '']) {
      expect(isCdnAddress(bad), isFalse, reason: bad);
    }
  });

  testWidgets('the user\'s own clean IPs are added, refused when not addresses, and taken away', (tester) async {
    final (control, state) = await start(tester);
    await openCleanIps(tester);
    expect(find.textContaining('هنوز هیچ؛ آدرس‌هایی را'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    expect(find.text('هنوز هیچ'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('clean-ips')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('clean-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '104.16.0.1  172.64.3.4:2053, 104.16.0.1');
    await tester.tap(find.widgetWithText(FilledButton, 'افزودن'));
    await tester.pumpAndSettle();
    expect(control.settings['cdn'], {
      'addresses': ['104.16.0.1', '172.64.3.4:2053'],
    });
    expect(find.byKey(const ValueKey('clean 172.64.3.4:2053')), findsOneWidget);

    // A name is no address: nothing of that try is added.
    await tester.tap(find.byKey(const ValueKey('clean-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '188.114.97.1 cdn.example.org');
    await tester.tap(find.widgetWithText(FilledButton, 'افزودن'));
    await tester.pumpAndSettle();
    expect(find.textContaining('آدرس IP نیست'), findsOneWidget);
    expect(state.cdnAddresses, ['104.16.0.1', '172.64.3.4:2053']);

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('حذف').first);
      await tester.pumpAndSettle();
    }
    expect(control.settings.containsKey('cdn'), isFalse);
  });

  testWidgets('the clean IPs a server gives for the network are shown beside the user\'s own', (tester) async {
    final (control, state) = await start(tester);
    await openCleanIps(tester);
    expect(find.text('از سرور شما'), findsNothing);
    control.cdnGiven['edge'] = {
      'clean': ['192.0.2.80', '192.0.2.81:2053'],
    };
    await state.refresh();
    await tester.pumpAndSettle();
    expect(find.text('از سرور شما'), findsOneWidget);
    expect(find.byKey(const ValueKey('given 192.0.2.81:2053')), findsOneWidget);
    // They are the server's: there is nothing to take away of them.
    expect(find.byTooltip('حذف'), findsNothing);
  });

  testWidgets('a search for clean IPs is followed, and what carried the way is put first', (tester) async {
    final (control, state) = await start(tester);
    await state.setCdnAddresses(['172.64.3.4']);
    await tester.pumpAndSettle();
    await openCleanIps(tester);

    final search = find.byKey(const ValueKey('clean-search'));
    await tester.scrollUntilVisible(search, 200, scrollable: find.byType(Scrollable).last);
    await tester.enterText(find.byKey(const ValueKey('clean-ranges')), '104.16.0.0/13  188.114.96.0/20');
    await tester.tap(search);
    await tester.pumpAndSettle();
    expect(control.cdnAsked, {
      'profile': 'edge',
      'ranges': ['104.16.0.0/13', '188.114.96.0/20'],
      'keep': true,
    });
    expect(find.byKey(const ValueKey('clean-stop')), findsOneWidget);

    control.cdnGoes('edge', 'searching', done: 120, total: 400, found: [
      {'address': '104.16.5.9', 'rtt_ms': 41},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('۱۲۰ از ۴۰۰ امتحان شد، ۱ پیدا شد.'), findsOneWidget);
    expect(find.byKey(const ValueKey('found 104.16.5.9')), findsOneWidget);

    control.cdnGoes('edge', 'checking', done: 1, total: 2, found: [
      {'address': '104.16.5.9', 'rtt_ms': 41},
      {'address': '104.17.8.2', 'rtt_ms': 63},
    ]);
    await tester.pumpAndSettle();
    expect(find.textContaining('در حال رد کردن راه از سریع‌ترین‌ها'), findsOneWidget);

    control.cdnGoes('edge', 'done', done: 2, total: 2, found: [
      {'address': '104.16.5.9', 'rtt_ms': 41, 'works': true},
    ]);
    await tester.pumpAndSettle();
    expect(find.text('۱ آدرس راه را می‌رساند و حالا اول آدرس‌های شماست.'), findsOneWidget);
    expect(state.cdnAddresses, ['104.16.5.9', '172.64.3.4']);
    expect(find.byKey(const ValueKey('clean 104.16.5.9')), findsOneWidget);
    expect(find.byKey(const ValueKey('clean-search')), findsOneWidget);

    // Stopped, it says so.
    await tester.ensureVisible(find.byKey(const ValueKey('clean-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('clean-search')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('clean-stop')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('clean-stop')));
    await tester.pumpAndSettle();
    expect(control.calls, contains('cdn.cancel'));
    control.cdnGoes('edge', 'cancelled', done: 40, total: 400);
    await tester.pumpAndSettle();
    expect(find.text('جستجو متوقف شد.'), findsOneWidget);
  });

  testWidgets('a profile with a way through a CDN offers the search in its menu', (tester) async {
    final (_, state) = await start(tester);
    expect(AppState.hasCdnWay(state.profiles.firstWhere((p) => p.id == 'edge')), isTrue);
    expect(state.profiles.where(AppState.hasCdnWay).length, 1);
  });
}
