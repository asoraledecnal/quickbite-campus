// Phone-model compatibility test.
//
// Runs the whole customer and vendor flow on common phone screen sizes and
// saves a screenshot of every screen to test/devices/goldens/<phone>/.
// Any layout overflow or exception fails the test.
//
//   flutter test test/devices                    # compare with saved screenshots
//   flutter test test/devices --update-goldens   # save new screenshots
//
// Sizes are logical pixels (dp) as Flutter sees them.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quickbite_campus/core/format.dart';
import 'package:quickbite_campus/data/payment_gateway.dart';
import 'package:quickbite_campus/data/repository.dart';
import 'package:quickbite_campus/main.dart';

class Phone {
  const Phone(this.id, this.label, this.size, {this.dpr = 2.0, this.textScale = 1.0});
  final String id;
  final String label;
  final Size size;
  final double dpr;
  final double textScale;
}

const phones = [
  Phone('01_small_320x568', 'Small phone (iPhone SE 1st gen, older budget Android)', Size(320, 568)),
  Phone('02_infinix_360x800', 'Infinix HD+ class (team test phone size)', Size(360, 800)),
  Phone('03_galaxy_a_384x854', 'Samsung Galaxy A series', Size(384, 854)),
  Phone('04_iphone_390x844', 'iPhone 13/14', Size(390, 844), dpr: 3),
  Phone('05_redmi_393x873', 'Xiaomi Redmi Note series', Size(393, 873)),
  Phone('06_pixel_412x915', 'Google Pixel 7 / large Android', Size(412, 915), dpr: 2.625),
  Phone('07_bigtext_360x800', 'Infinix size with Large font (130%)', Size(360, 800), textScale: 1.3),
  Phone('08_landscape_800x360', 'Phone turned sideways', Size(800, 360)),
];

Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest) {
    final loader = FontLoader(family['family'] as String);
    for (final f in family['fonts'] as List) {
      loader.addFont(rootBundle.load(f['asset'] as String));
    }
    await loader.load();
  }
}

DateTime lunch() => DateTime(2026, 11, 17, 11, 42);

void main() {
  setUpAll(loadFonts);

  for (final phone in phones) {
    testWidgets('${phone.id}: ${phone.label}', (tester) async {
      tester.view.physicalSize = phone.size * phone.dpr;
      tester.view.devicePixelRatio = phone.dpr;
      tester.platformDispatcher.textScaleFactorTestValue = phone.textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final repo = DemoRepository(clock: lunch);
      await tester.pumpWidget(QuickBiteApp(repo: repo, payments: MockPaymentGateway(delay: Duration.zero)));
      await tester.pumpAndSettle();

      var n = 0;
      Future<void> shot(String name) async {
        await tester.pumpAndSettle();
        n++;
        await expectLater(
          find.byType(QuickBiteApp),
          matchesGoldenFile('goldens/${phone.id}/${n.toString().padLeft(2, '0')}_$name.png'),
        );
      }

      Future<void> reveal(Finder f) async {
        if (f.evaluate().isEmpty) {
          final list = find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first;
          await tester.scrollUntilVisible(f, 120, scrollable: list);
        }
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder f) async {
        await reveal(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> top() async {
        final lists = find.byType(Scrollable);
        if (lists.evaluate().isNotEmpty) {
          final pos = tester.state<ScrollableState>(lists.last).position;
          pos.jumpTo(0);
          await tester.pumpAndSettle();
        }
      }

      // Customer
      await shot('login');
      await tap(find.byKey(const Key('goSignUp')));
      await shot('signup');
      await tap(find.byKey(const Key('createAccount'))); // empty → messages
      await top();
      await shot('signup_errors');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tap(find.byKey(const Key('demoCustomer')));
      await shot('home');
      await tap(find.text('Rice Meals Stall'));
      await shot('store_menu');
      await tap(find.byKey(const Key('add-m1')));
      await tap(find.byKey(const Key('add-m3')));
      await tap(find.byKey(const Key('add-m7')));
      await top();
      await shot('store_menu_with_order');
      await tap(find.byKey(const Key('viewOrder')));
      final slot = repo.slotsFor('s1').firstWhere((s) => !s.isFull);
      await tap(find.text('${clock(slot.start)} – ${clock(slot.end)}'));
      await top();
      await shot('order_details');
      await tap(find.byKey(const Key('proceedToPay')));
      await shot('payment');
      await tap(find.byKey(const Key('pay')));
      await shot('order_confirmed');
      await tap(find.byKey(const Key('track')));
      await shot('tracking');
      final order = repo.ordersForStore('s1').last;
      repo.advanceOrder(order.id);
      repo.advanceOrder(order.id);
      await top();
      await shot('tracking_ready');
      await tap(find.byTooltip('Back'));
      await shot('my_orders');
      await tap(find.text('Profile'));
      await shot('profile');
      await tap(find.byKey(const Key('signOut')));

      // Vendor
      await tap(find.byKey(const Key('demoVendor')));
      await shot('vendor_dashboard');
      await tap(find.text('Menu & stock'));
      await shot('vendor_stock');

      expect(tester.takeException(), isNull);
    });
  }
}
