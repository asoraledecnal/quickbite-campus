import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quickbite_campus/core/format.dart';
import 'package:quickbite_campus/data/payment_gateway.dart';
import 'package:quickbite_campus/data/repository.dart';
import 'package:quickbite_campus/main.dart';

/// End-to-end flows through the real screens. Clock fixed at lunchtime so
/// stalls are open.
DateTime lunch() => DateTime(2026, 11, 17, 11, 42);

Future<DemoRepository> startApp(WidgetTester tester, {Size size = const Size(360, 800)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final repo = DemoRepository(clock: lunch);
  await tester.pumpWidget(QuickBiteApp(repo: repo, payments: MockPaymentGateway(delay: Duration.zero)));
  await tester.pumpAndSettle();
  return repo;
}

/// Scrolls the current page until [f] is built (lists build lazily).
Future<void> reveal(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    final list = find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(f, 150, scrollable: list);
  }
  await tester.ensureVisible(f);
}

Future<void> tap(WidgetTester tester, Finder f) async {
  await reveal(tester, f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('login has no user-type picker; wrong password shows an error', (tester) async {
    await startApp(tester);
    expect(find.text('Student'), findsNothing);
    expect(find.text('I am a'), findsNothing);
    await tester.enterText(find.byKey(const Key('email')), 'nobody@g.batstate-u.edu.ph');
    await tester.enterText(find.byKey(const Key('password')), 'wrongpass');
    await tap(tester, find.byKey(const Key('signIn')));
    expect(find.text('Wrong login or password.'), findsOneWidget);
  });

  testWidgets('create account: user type is chosen here and kept', (tester) async {
    await startApp(tester);
    await tap(tester, find.byKey(const Key('goSignUp')));
    expect(find.text('Create an account'), findsWidgets);

    // Submitting empty shows every message, including the user type.
    await tap(tester, find.byKey(const Key('createAccount')));
    expect(find.text('Choose what you are on campus.'), findsOneWidget);
    final list = find.descendant(of: find.byType(ListView).last, matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const Key('su-name')), -150, scrollable: list);
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('su-name')), 'Ramon Cruz');
    await tester.enterText(find.byKey(const Key('su-email')), 'ramon.cruz@g.batstate-u.edu.ph');
    await tester.enterText(find.byKey(const Key('su-password')), 'guardpass1');
    await tester.enterText(find.byKey(const Key('su-confirm')), 'guardpass2');
    await tap(tester, find.byKey(const Key('role-guard')));
    await tap(tester, find.byKey(const Key('createAccount')));
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('su-confirm')), 'guardpass1');
    await tap(tester, find.byKey(const Key('createAccount')));
    expect(find.textContaining('Ramon'), findsOneWidget); // Home greeting

    await tap(tester, find.text('Profile'));
    expect(find.text('Ramon Cruz'), findsOneWidget);
    expect(find.text('Guard'), findsOneWidget);

    // Sign out and back in: the role comes from the account.
    await tap(tester, find.byKey(const Key('signOut')));
    await tester.enterText(find.byKey(const Key('email')), 'ramon.cruz@g.batstate-u.edu.ph');
    await tester.enterText(find.byKey(const Key('password')), 'guardpass1');
    await tap(tester, find.byKey(const Key('signIn')));
    await tap(tester, find.text('Profile'));
    expect(find.text('Guard'), findsOneWidget);
  });

  testWidgets('customer orders, tracks, vendor marks ready; navigation never dead-ends', (tester) async {
    final repo = await startApp(tester);
    await tap(tester, find.byKey(const Key('demoCustomer')));

    await tap(tester, find.text('Rice Meals Stall'));
    expect(find.text('Sold out'), findsOneWidget);
    expect(find.byKey(const Key('add-m2')), findsNothing);
    await tap(tester, find.byKey(const Key('add-m1')));

    // BUG-005: the open order is visible from Home.
    await tap(tester, find.byTooltip('Back'));
    expect(find.byKey(const Key('cartStrip')), findsOneWidget);
    expect(find.text('Your order · 1 item'), findsOneWidget);
    await tap(tester, find.byKey(const Key('cartStrip')));

    await tap(tester, find.byKey(const Key('proceedToPay')));
    expect(find.text('Choose a pickup time.'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    final slot = repo.slotsFor('s1').firstWhere((s) => !s.isFull);
    await tap(tester, find.text('${clock(slot.start)} – ${clock(slot.end)}'));
    expect(find.byKey(const Key('slotFeeNotice')), findsOneWidget, reason: 'the ₱2 slot fee is explained before paying');
    await tap(tester, find.byKey(const Key('proceedToPay')));
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.textContaining('pickup-slot fee ₱2.00'), findsOneWidget);
    await tap(tester, find.byKey(const Key('pay')));

    expect(find.text('Order confirmed!'), findsOneWidget);
    final order = repo.ordersForStore('s1').last;
    await tap(tester, find.byKey(const Key('track')));

    // BUG-004: tracking has a back arrow and the bottom navigation.
    expect(find.text('Order received'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    repo.advanceOrder(order.id);
    repo.advanceOrder(order.id);
    await tester.pumpAndSettle();
    expect(find.text('Ready for pickup'), findsWidgets);

    await tap(tester, find.byTooltip('Back'));
    expect(find.text('My orders'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('cancel keeps a way out', (tester) async {
    final repo = await startApp(tester);
    await tap(tester, find.byKey(const Key('demoCustomer')));
    await tap(tester, find.text('Rice Meals Stall'));
    await tap(tester, find.byKey(const Key('add-m3')));
    await tap(tester, find.byKey(const Key('viewOrder')));
    final slot = repo.slotsFor('s1').firstWhere((s) => !s.isFull);
    await tap(tester, find.text('${clock(slot.start)} – ${clock(slot.end)}'));
    await tap(tester, find.byKey(const Key('proceedToPay')));
    await tap(tester, find.byKey(const Key('pay')));
    await tap(tester, find.byKey(const Key('track')));
    await tap(tester, find.byKey(const Key('cancelOrder')));
    await tap(tester, find.text('Cancel order').last);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('vendor: To-cook counts, mark ready, sold-out toggle', (tester) async {
    final repo = await startApp(tester);
    await tap(tester, find.byKey(const Key('demoVendor')));
    expect(find.text('Accepting orders'), findsOneWidget);
    expect(find.text('To cook'), findsWidgets);
    await tap(tester, find.byKey(const Key('ready-QB-4823')));
    expect(find.byKey(const Key('handover-QB-4823')), findsOneWidget);

    await tap(tester, find.text('Menu & stock'));
    await tap(tester, find.byKey(const Key('stock-m1')));
    expect(repo.menuItem('m1')!.isSoldOut, isTrue);
  });

  testWidgets('BUG-006: add buttons have 48x48 touch targets', (tester) async {
    await startApp(tester);
    await tap(tester, find.byKey(const Key('demoCustomer')));
    await tap(tester, find.text('Rice Meals Stall'));
    final size = tester.getSize(find.byKey(const Key('add-m1')));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });
}
