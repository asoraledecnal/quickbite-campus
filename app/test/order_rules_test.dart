import 'package:flutter_test/flutter_test.dart';
import 'package:quickbite_campus/data/payment_gateway.dart';
import 'package:quickbite_campus/data/repository.dart';
import 'package:quickbite_campus/domain/models.dart';
import 'package:quickbite_campus/domain/order_rules.dart';
import 'package:quickbite_campus/state/session.dart';

/// Unit tests for every rule in .claude/skills/order-logic.
void main() {
  final now = DateTime(2026, 11, 17, 11, 42);
  late DemoRepository repo;
  late MockPaymentGateway pay;
  late Session session;

  PickupSlot openSlot() => repo.slotsFor('s1').firstWhere((s) => !s.isFull);
  PickupSlot fullSlot() => repo.slotsFor('s1').firstWhere((s) => s.isFull);

  setUp(() {
    repo = DemoRepository(clock: () => now);
    pay = MockPaymentGateway(delay: Duration.zero);
    session = Session(repo, pay)
      ..createAccount(name: 'Maria Santos', email: 'maria.santos@g.batstate-u.edu.ph', password: 'password1', role: UserRole.faculty);
  });

  group('Rule 1: slot capacity', () {
    test('full slot does not accept orders', () {
      expect(OrderRules.slotAcceptsOrder(fullSlot()), isFalse);
    });

    test('last place in a slot can be booked, then the slot is full', () async {
      final s = openSlot();
      s.bookedCount = s.capacity - 1;
      session
        ..add(repo.menuItem('m1')!)
        ..selectSlot(s.id);
      await session.payAndPlace(PaymentMethod.gcash);
      expect(s.isFull, isTrue);

      session
        ..add(repo.menuItem('m1')!)
        ..selectSlot(s.id);
      expect(() => session.checkCart(), throwsA(isA<OrderRuleException>()));
    });

    test('a slot that has ended does not accept orders', () {
      final s = openSlot();
      expect(OrderRules.slotAcceptsOrder(s, now: s.end), isFalse);
    });
  });

  group('Rule 2: sold-out items', () {
    test('cannot add a sold-out item', () {
      session.add(repo.menuItem('m2')!); // tortang talong, sold out in seed
      expect(session.cartIsEmpty, isTrue);
    });

    test('item sells out mid-checkout → payment is blocked and nothing is booked', () async {
      final s = openSlot();
      final before = s.bookedCount;
      session
        ..add(repo.menuItem('m1')!)
        ..selectSlot(s.id);
      session.checkCart(); // fine at "Proceed to pay"
      repo.setItemAvailable('m1', false); // vendor toggles sold out
      await expectLater(session.payAndPlace(PaymentMethod.gcash), throwsA(isA<OrderRuleException>()));
      expect(s.bookedCount, before);
      expect(session.cartIsEmpty, isFalse, reason: 'cart kept so the user can fix it');
    });

    test('cannot order more than the daily limit left', () {
      final sinigang = repo.menuItem('m4')!; // 2 left in seed
      session
        ..add(sinigang)
        ..add(sinigang)
        ..add(sinigang);
      expect(session.quantityOf('m4'), 2);
    });
  });

  group('Rule 3: cancellation', () {
    test('customer can cancel while placed; slot and stock are released and payment refunded', () async {
      final s = openSlot();
      final before = s.bookedCount;
      session
        ..add(repo.menuItem('m3')!)
        ..selectSlot(s.id);
      final o = await session.payAndPlace(PaymentMethod.maya);
      expect(s.bookedCount, before + 1);

      repo.cancelOrder(o.id, session.user!);
      expect(o.status, OrderStatus.cancelled);
      expect(o.payment!.status, PaymentStatus.refunded);
      expect(OrderRules.refundOnCancel(o), o.total);
      expect(OrderRules.refundOnCancel(o), greaterThanOrEqualTo(kPickupSlotFee));
      expect(s.bookedCount, before);
    });

    test('customer cannot cancel once preparing', () async {
      session
        ..add(repo.menuItem('m3')!)
        ..selectSlot(openSlot().id);
      final o = await session.payAndPlace(PaymentMethod.gcash);
      repo.advanceOrder(o.id);
      expect(() => repo.cancelOrder(o.id, session.user!), throwsA(isA<OrderRuleException>()));
    });
  });

  group('Rule 4: status machine and pickup code', () {
    test('vendor moves placed → preparing → ready → pickedUp, no code typed', () async {
      session
        ..add(repo.menuItem('m1')!)
        ..selectSlot(openSlot().id);
      final o = await session.payAndPlace(PaymentMethod.gcash);
      expect(o.status, OrderStatus.placed);
      repo.advanceOrder(o.id);
      expect(o.status, OrderStatus.preparing);
      expect(() => repo.markPickedUp(o.id, byVendor: true), throwsA(isA<OrderRuleException>()), reason: 'not ready yet');
      repo.advanceOrder(o.id);
      expect(o.status, OrderStatus.ready);
      repo.markPickedUp(o.id, byVendor: true);
      expect(o.status, OrderStatus.pickedUp);
      expect(o.history[OrderStatus.pickedUp], isNotNull);
      expect(() => repo.advanceOrder(o.id), throwsA(isA<OrderRuleException>()));
    });

    test('customer confirms pickup once the order is ready', () async {
      session
        ..add(repo.menuItem('m1')!)
        ..selectSlot(openSlot().id);
      final o = await session.payAndPlace(PaymentMethod.gcash);
      expect(() => repo.markPickedUp(o.id, byVendor: false), throwsA(isA<OrderRuleException>()), reason: 'still placed');
      repo
        ..advanceOrder(o.id)
        ..advanceOrder(o.id);
      repo.markPickedUp(o.id, byVendor: false);
      expect(o.status, OrderStatus.pickedUp);
      expect(() => repo.markPickedUp(o.id, byVendor: false), throwsA(isA<OrderRuleException>()), reason: 'already done');
    });

    test('customers cannot move orders forward', () {
      expect(OrderRules.canTransition(OrderStatus.placed, OrderStatus.preparing, byVendor: false), isFalse);
      expect(OrderRules.canTransition(OrderStatus.preparing, OrderStatus.ready, byVendor: false), isFalse);
      expect(OrderRules.canTransition(OrderStatus.ready, OrderStatus.pickedUp, byVendor: false), isTrue);
      expect(OrderRules.canTransition(OrderStatus.placed, OrderStatus.cancelled, byVendor: false), isTrue);
      expect(OrderRules.canTransition(OrderStatus.preparing, OrderStatus.cancelled, byVendor: false), isFalse);
    });
  });

  group('Payment mock', () {
    test('failed payment creates no order and keeps the cart', () async {
      final s = openSlot();
      final before = s.bookedCount;
      session
        ..add(repo.menuItem('m1')!)
        ..selectSlot(s.id);
      pay.failNext = true;
      await expectLater(session.payAndPlace(PaymentMethod.gcash), throwsA(isA<OrderRuleException>()));
      expect(repo.ordersForCustomer(session.user!.id), isEmpty);
      expect(s.bookedCount, before);
      expect(session.cartIsEmpty, isFalse);
    });

    test('total = subtotal + pickup-slot fee', () async {
      session
        ..add(repo.menuItem('m1')!)
        ..add(repo.menuItem('m3')!)
        ..add(repo.menuItem('m3')!)
        ..selectSlot(openSlot().id);
      expect(session.cartSubtotal, 17500);
      final o = await session.payAndPlace(PaymentMethod.gcash);
      expect(o.total, 17500 + kPickupSlotFee);
      expect(o.payment!.amount, o.total);
    });
  });

  group('BUG-001 / BUG-003: stall must be taking orders', () {
    test('paused stall: payment is blocked and nothing is booked', () async {
      final s = openSlot();
      final before = s.bookedCount;
      session
        ..add(repo.menuItem('m1')!)
        ..selectSlot(s.id);
      repo.setStoreOpen('s1', false);
      await expectLater(session.payAndPlace(PaymentMethod.gcash), throwsA(isA<OrderRuleException>()));
      expect(s.bookedCount, before);
    });

    test('after closing time the stall is closed and offers no slots', () {
      final evening = DemoRepository(clock: () => DateTime(2026, 11, 17, 19, 5));
      final st = evening.store('s1')!;
      expect(st.isOpenAt(evening.now()), isFalse);
      expect(evening.slotsFor('s1'), isEmpty);
    });

    test('slots never go past closing time', () {
      final late = DemoRepository(clock: () => DateTime(2026, 11, 17, 16, 21));
      final st = late.store('s1')!; // closes 5:00 PM
      final slots = late.slotsFor('s1');
      expect(slots, isNotEmpty);
      expect(slots.every((x) => st.withinHours(x.start, x.end)), isTrue);
      expect(slots.last.end.hour * 60 + slots.last.end.minute, lessThanOrEqualTo(st.closesAt));
    });

    test('before opening the stall is closed', () {
      final early = DemoRepository(clock: () => DateTime(2026, 11, 17, 6, 30));
      expect(early.store('s1')!.isOpenAt(early.now()), isFalse); // opens 7:00
      expect(early.store('s2')!.isOpenAt(early.now()), isTrue); // opens 6:00
    });
  });

  group('Accounts: user type is chosen at sign-up', () {
    test('new account keeps its role and can sign in again', () {
      final u = repo.signIn('MARIA.SANTOS@g.batstate-u.edu.ph', 'password1');
      expect(u, isNotNull);
      expect(u!.role, UserRole.faculty);
      expect(u.name, 'Maria Santos');
    });

    test('wrong password is rejected', () {
      expect(repo.signIn('maria.santos@g.batstate-u.edu.ph', 'nope'), isNull);
      expect(session.signIn(email: 'maria.santos@g.batstate-u.edu.ph', password: 'nope'), 'Wrong login or password.');
    });

    test('same email cannot sign up twice', () {
      final err = Session(repo, pay).createAccount(name: 'X', email: 'maria.santos@g.batstate-u.edu.ph', password: 'password1', role: UserRole.staff);
      expect(err, contains('already exists'));
    });

    test('nobody can make themselves a vendor at sign-up', () {
      final err = Session(repo, pay).createAccount(name: 'X', email: 'x@g.batstate-u.edu.ph', password: 'password1', role: UserRole.vendor);
      expect(err, contains('QuickBite team'));
    });
  });

  test('order codes are unique', () async {
    final codes = <String>{...repo.ordersForStore('s1').map((o) => o.code)};
    for (var i = 0; i < 3; i++) {
      session
        ..add(repo.menuItem('m5')!)
        ..selectSlot(repo.slotsFor('s1').lastWhere((s) => !s.isFull).id);
      final o = await session.payAndPlace(PaymentMethod.gcash);
      expect(codes.add(o.code), isTrue);
    }
  });
}
