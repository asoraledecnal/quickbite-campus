import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quickbite_campus/data/repository.dart';
import 'package:quickbite_campus/data/seed.dart' show kDemoPassword;
import 'package:quickbite_campus/data/supabase_repository.dart';
import 'package:quickbite_campus/domain/models.dart';
import 'package:quickbite_campus/domain/order_rules.dart';

import 'widget_test.dart' show reveal, startApp, tap;

/// Vendor menu editing: add, edit, remove a dish, rename the stall.
void main() {
  final now = DateTime(2026, 11, 17, 11, 42);
  late DemoRepository repo;

  setUp(() => repo = DemoRepository(clock: () => now));

  MenuItem draft({String id = '', String name = 'Pork BBQ with rice', int price = 8500, int? limit}) =>
      MenuItem(id: id, storeId: 's1', name: name, category: 'Rice meals', price: price, dailyLimit: limit);

  group('add / edit / remove dish', () {
    test('a new dish gets an id and shows on the menu', () async {
      final before = repo.menuFor('s1').length;
      final saved = await repo.saveMenuItem(draft(limit: 10));
      expect(saved.id, isNotEmpty);
      expect(repo.menuFor('s1').length, before + 1);
      expect(repo.menuItem(saved.id)!.remaining, 10);
    });

    test('editing changes name, price, limit and photo of the same dish', () async {
      await repo.saveMenuItem(draft(id: 'm1', name: 'Chicken adobo (big)', price: 9000)..photo = '/tmp/adobo.jpg');
      final m = repo.menuItem('m1')!;
      expect(m.name, 'Chicken adobo (big)');
      expect(m.price, 9000);
      expect(m.photo, '/tmp/adobo.jpg');
    });

    test('bad values are refused', () async {
      expect(() => repo.saveMenuItem(draft(name: ' ')), throwsA(isA<OrderRuleException>()));
      expect(() => repo.saveMenuItem(draft(price: 0)), throwsA(isA<OrderRuleException>()));
      expect(() => repo.saveMenuItem(draft(price: MenuRules.maxPrice + 1)), throwsA(isA<OrderRuleException>()));
      expect(() => repo.saveMenuItem(draft(limit: 0)), throwsA(isA<OrderRuleException>()));
    });

    test('a dish no order used is erased for good', () async {
      final added = await repo.saveMenuItem(draft());
      expect(await repo.deleteMenuItem(added.id), isTrue);
      expect(repo.menuItem(added.id), isNull);
      expect(repo.menuFor('s1').any((m) => m.id == added.id), isFalse);
    });

    test('a dish past orders used leaves the menu but the orders still find it', () async {
      // m1 is in a demo order (QB-4826).
      expect(await repo.deleteMenuItem('m1'), isFalse);
      expect(repo.menuFor('s1').any((m) => m.id == 'm1'), isFalse);
      expect(repo.menuItem('m1'), isNotNull);
    });

    test('the stall can be renamed and given a picture', () async {
      await repo.updateStore('s1', name: "Aling Nena's Rice Meals", photo: '/tmp/stall.jpg', opensAt: 420, closesAt: 1020);
      expect(repo.store('s1')!.name, "Aling Nena's Rice Meals");
      expect(repo.store('s1')!.photo, '/tmp/stall.jpg');
      expect(() => repo.updateStore('s1', name: 'x', opensAt: 420, closesAt: 1020), throwsA(isA<OrderRuleException>()));
      expect(() => repo.updateStore('s1', name: 'Okay name', opensAt: 900, closesAt: 600), throwsA(isA<OrderRuleException>()));
    });

    test('new hours change the pickup slots', () async {
      await repo.updateStore('s1', name: 'Rice Meals Stall', opensAt: 13 * 60, closesAt: 14 * 60);
      final slots = repo.slotsFor('s1');
      expect(slots, isNotEmpty);
      expect(slots.where((s) => s.bookedCount == 0).every((s) => s.start.hour == 13), isTrue);
    });

    test('a removed dish cannot be ordered even if it is in a cart', () async {
      await repo.deleteMenuItem('m1');
      final items = [const OrderItem(menuItemId: 'm1', name: 'Chicken adobo with rice', unitPrice: 7500, quantity: 1)];
      expect(OrderRules.soldOutItems(items, repo.menuItem), ['Chicken adobo with rice']);
    });
  });

  group('sign in with SR-Code, username or stall name', () {
    test('a student signs in with their SR-Code', () {
      repo.createAccount(name: 'Ana Reyes', email: 'ana@g.batstate-u.edu.ph', password: 'password1',
          role: UserRole.student, username: '23-02199');
      expect(repo.signIn('23-02199', 'password1')?.email, 'ana@g.batstate-u.edu.ph');
      expect(repo.signIn('23-02199', 'wrong'), isNull);
    });

    test('usernames are unique and have a safe format', () {
      repo.createAccount(name: 'Ana Reyes', email: 'ana@g.batstate-u.edu.ph', password: 'password1',
          role: UserRole.student, username: 'ana');
      expect(() => repo.createAccount(name: 'Ana Two', email: 'ana2@gmail.com', password: 'password1',
          role: UserRole.staff, username: 'ANA'), throwsA(isA<OrderRuleException>()));
      expect(() => repo.createAccount(name: 'Bad', email: 'bad@gmail.com', password: 'password1',
          role: UserRole.staff, username: 'a b'), throwsA(isA<OrderRuleException>()));
      expect(LoginRules.problem('23-02199'), isNull);
      expect(LoginRules.problem('x@y'), isNotNull);
    });

    test('a vendor signs in with the stall name', () {
      expect(repo.signIn('rice meals stall', kDemoPassword)?.storeId, 's1');
    });
  });

  group('stall owner sign-up', () {
    test('creates a vendor account with its own new stall', () async {
      final u = await repo.createVendorAccountAsync(
        name: 'Nena Reyes', email: 'nena@gmail.com', password: 'password1',
        stallName: "Aling Nena's", location: 'Main canteen', opensAt: 420, closesAt: 900);
      expect(u.role, UserRole.vendor);
      final st = repo.store(u.storeId!)!;
      expect(st.name, "Aling Nena's");
      expect(repo.slotsFor(st.id), isNotEmpty);
      expect(repo.signIn('nena@gmail.com', 'password1')?.storeId, st.id);
    });

    test('cannot reuse an email or give bad hours', () async {
      expect(() => repo.createVendorAccountAsync(name: 'X Y', email: 'juan.delacruz@g.batstate-u.edu.ph', password: 'password1',
          stallName: 'Stall', location: 'Main canteen', opensAt: 420, closesAt: 900), throwsA(isA<OrderRuleException>()));
      expect(() => repo.createVendorAccountAsync(name: 'X Y', email: 'new@gmail.com', password: 'password1',
          stallName: 'Stall', location: 'Main canteen', opensAt: 900, closesAt: 900), throwsA(isA<OrderRuleException>()));
    });

    test('a stall waiting for approval is closed to orders', () {
      final st = repo.store('s1')!..approved = false;
      expect(st.isOpenAt(now), isFalse);
    });
  });

  testWidgets('vendor adds a dish from Menu & stock and customers see it', (tester) async {
    final repo = await startApp(tester);
    await tap(tester, find.byKey(const Key('demoVendor')));
    await tap(tester, find.text('Menu & stock'));
    await tap(tester, find.byKey(const Key('addDish')));
    expect(find.text('Add a dish'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('dish-name')), 'Pork BBQ with rice');
    await tap(tester, find.text('Rice meals').last);
    await tester.enterText(find.byKey(const Key('dish-price')), '85');
    await tap(tester, find.byKey(const Key('saveDish')));

    await reveal(tester, find.text('Pork BBQ with rice'));
    expect(find.text('Pork BBQ with rice'), findsOneWidget);
    final added = repo.menuFor('s1').firstWhere((m) => m.name == 'Pork BBQ with rice');
    expect(added.price, 8500);
    expect(added.category, 'Rice meals');
  });

  testWidgets('a stall owner registers from the sign-up screen', (tester) async {
    final repo = await startApp(tester);
    await tap(tester, find.byKey(const Key('goSignUp')));
    await tap(tester, find.byKey(const Key('kind-vendor')));
    await tester.enterText(find.byKey(const Key('su-name')), 'Nena Reyes');
    await tester.enterText(find.byKey(const Key('su-email')), 'nena@gmail.com');
    await tester.enterText(find.byKey(const Key('su-password')), 'password1');
    await tester.enterText(find.byKey(const Key('su-confirm')), 'password1');
    await tester.enterText(find.byKey(const Key('su-stall')), "Aling Nena's");
    await tap(tester, find.byKey(const Key('createAccount')));
    expect(find.text('Accepting orders'), findsOneWidget);
    expect(find.text("Aling Nena's"), findsOneWidget);
    expect(repo.stores.any((s) => s.name == "Aling Nena's"), isTrue);
  });

  testWidgets('vendor deletes a dish from its edit screen', (tester) async {
    final repo = await startApp(tester);
    await tap(tester, find.byKey(const Key('demoVendor')));
    await tap(tester, find.text('Menu & stock'));
    await tap(tester, find.byKey(const Key('dish-m6')));
    await tap(tester, find.byKey(const Key('deleteDish')));
    await tap(tester, find.byKey(const Key('confirmDelete')));
    expect(repo.menuItem('m6'), isNull, reason: 'Extra rice is in no order, so it is erased');
    expect(find.text('Extra rice deleted.'), findsOneWidget);
  });

  testWidgets('vendor renames the stall', (tester) async {
    final repo = await startApp(tester);
    await tap(tester, find.byKey(const Key('demoVendor')));
    await tap(tester, find.text('Menu & stock'));
    await tap(tester, find.byKey(const Key('editStall')));
    await tester.enterText(find.byKey(const Key('stall-name')), "Aling Nena's");
    await tap(tester, find.byKey(const Key('saveStall')));
    expect(repo.store('s1')!.name, "Aling Nena's");
  });

  test('Manila time does not depend on the phone time zone', () {
    // 03:30 UTC = 11:30 in Manila.
    final wall = SupabaseRepository.manila(DateTime.utc(2026, 12, 2, 3, 30));
    expect([wall.hour, wall.minute, wall.isUtc], [11, 30, false]);
    expect(SupabaseRepository.fromManila(wall), DateTime.utc(2026, 12, 2, 3, 30));
    expect(SupabaseRepository.slotIdFor('s1', wall), 's1@2026-12-02T11:30');
  });
}
