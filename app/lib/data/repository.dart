import 'package:material_ui/material_ui.dart' show ChangeNotifier;

import '../domain/models.dart';
import '../domain/order_rules.dart';
import 'seed.dart';

/// Data access for the app. The UI talks only to this interface, so a
/// Firebase or Supabase version can replace [DemoRepository] later.
abstract class QuickBiteRepository extends ChangeNotifier {
  /// Current time. Injected so tests and demos can fix the clock.
  DateTime now();

  // ---- Accounts (demo: in memory; real backend: Firebase / Supabase Auth) ----

  /// Returns the user, or null when the email or password is wrong.
  AppUser? signIn(String email, String password);

  /// Creates a customer account. The role is chosen here, once.
  /// Throws [OrderRuleException] when the email is already used.
  AppUser createAccount({required String name, required String email, required String password, required UserRole role});

  List<Store> get stores;
  Store? store(String id);
  List<MenuItem> menuFor(String storeId);
  MenuItem? menuItem(String id);
  List<PickupSlot> slotsFor(String storeId);
  PickupSlot? slot(String id);

  List<Order> ordersForCustomer(String customerId);
  List<Order> ordersForStore(String storeId);
  Order? order(String id);

  /// Validates with [OrderRules], books the slot, and saves the order.
  Order placeOrder({
    required AppUser customer,
    required String storeId,
    required String slotId,
    required List<OrderItem> items,
    required Payment Function(String orderId, int amount) pay,
  });

  void cancelOrder(String orderId, AppUser by);
  void advanceOrder(String orderId);
  bool confirmPickup(String orderId, String code);
  void setItemAvailable(String itemId, bool available);
  void setStoreOpen(String storeId, bool open);
}

/// In-memory data for the prototype. Resets when the app restarts.
class DemoRepository extends QuickBiteRepository {
  DemoRepository({DateTime Function()? clock}) : _now = clock ?? DateTime.now {
    final now = _now();
    _stores = seedStores();
    _menu = seedMenu();
    _slots = seedSlots(_stores, now);
    _orders = seedOrders(_slots, now);
    for (final (u, pw) in seedAccounts()) {
      _accounts[u.email.toLowerCase()] = (u, pw);
    }
  }

  /// email → (user, password). DEMO ONLY: plain text in memory, gone on restart.
  /// A real build must use Firebase / Supabase Auth and never store passwords.
  final Map<String, (AppUser, String)> _accounts = {};

  @override
  AppUser? signIn(String email, String password) {
    final a = _accounts[email.trim().toLowerCase()];
    if (a == null || a.$2 != password) return null;
    return a.$1;
  }

  @override
  AppUser createAccount({required String name, required String email, required String password, required UserRole role}) {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw OrderRuleException('An account with this email already exists. Sign in instead.');
    }
    if (role == UserRole.vendor || role == UserRole.admin) {
      throw OrderRuleException('Vendor accounts are set up by the QuickBite team.');
    }
    final user = AppUser(id: 'u-$key', name: name.trim(), email: email.trim(), role: role);
    _accounts[key] = (user, password);
    return user;
  }

  final DateTime Function() _now;

  @override
  DateTime now() => _now();
  late final List<Store> _stores;
  late final List<MenuItem> _menu;
  late final List<PickupSlot> _slots;
  late final List<Order> _orders;
  int _nextCode = 4821;

  @override
  List<Store> get stores => List.unmodifiable(_stores);

  @override
  Store? store(String id) => _stores.where((s) => s.id == id).firstOrNull;

  @override
  List<MenuItem> menuFor(String storeId) => _menu.where((m) => m.storeId == storeId).toList();

  @override
  MenuItem? menuItem(String id) => _menu.where((m) => m.id == id).firstOrNull;

  @override
  /// The next six pickup slots that have not ended.
  List<PickupSlot> slotsFor(String storeId) {
    final now = _now();
    return (_slots.where((s) => s.storeId == storeId && s.end.isAfter(now)).toList()
          ..sort((a, b) => a.start.compareTo(b.start)))
        .take(6)
        .toList();
  }

  @override
  PickupSlot? slot(String id) => _slots.where((s) => s.id == id).firstOrNull;

  @override
  List<Order> ordersForCustomer(String customerId) =>
      _orders.where((o) => o.customerId == customerId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  List<Order> ordersForStore(String storeId) =>
      _orders.where((o) => o.storeId == storeId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Order? order(String id) => _orders.where((o) => o.id == id).firstOrNull;

  String _newCode() {
    // Skip codes already used by seed orders.
    String code;
    do {
      code = 'QB-${_nextCode++}';
    } while (_orders.any((o) => o.code == code));
    return code;
  }

  @override
  Order placeOrder({
    required AppUser customer,
    required String storeId,
    required String slotId,
    required List<OrderItem> items,
    required Payment Function(String orderId, int amount) pay,
  }) {
    final now = _now();
    final s = slot(slotId);
    // Rule 2: re-check availability at payment time.
    OrderRules.validateCheckout(items: items, store: store(storeId), slot: s, lookup: menuItem, now: now);

    final id = 'o${now.microsecondsSinceEpoch}';
    final subtotal = OrderRules.subtotal(items);
    final payment = pay(id, subtotal + kPickupSlotFee);
    if (payment.status != PaymentStatus.succeeded) {
      throw OrderRuleException('Payment did not go through. You were not charged.');
    }

    final order = Order(
      id: id,
      code: _newCode(),
      customerId: customer.id,
      customerName: customer.name,
      customerRole: customer.role,
      storeId: storeId,
      slotId: slotId,
      items: List.unmodifiable(items),
      subtotal: subtotal,
      slotFee: kPickupSlotFee,
      createdAt: now,
      payment: payment,
    )..history[OrderStatus.placed] = now;

    s!.bookedCount++;
    for (final i in items) {
      menuItem(i.menuItemId)!.soldToday += i.quantity;
    }
    _orders.add(order);
    notifyListeners();
    return order;
  }

  @override
  void cancelOrder(String orderId, AppUser by) {
    final o = order(orderId)!;
    if (!OrderRules.customerCanCancel(o) || o.customerId != by.id) {
      throw OrderRuleException('This order can no longer be cancelled. The stall has started preparing it.');
    }
    o.status = OrderStatus.cancelled;
    o.history[OrderStatus.cancelled] = _now();
    o.payment?.status = PaymentStatus.refunded;
    slot(o.slotId)?.bookedCount--;
    for (final i in o.items) {
      final m = menuItem(i.menuItemId);
      if (m != null) m.soldToday = (m.soldToday - i.quantity).clamp(0, 1 << 30);
    }
    notifyListeners();
  }

  @override
  void advanceOrder(String orderId) {
    final o = order(orderId)!;
    final next = switch (o.status) {
      OrderStatus.placed => OrderStatus.preparing,
      OrderStatus.preparing => OrderStatus.ready,
      _ => null,
    };
    if (next == null || !OrderRules.canTransition(o.status, next, byVendor: true)) {
      throw OrderRuleException('This order cannot move forward from "${o.status.label}".');
    }
    o.status = next;
    o.history[next] = _now();
    notifyListeners();
  }

  @override
  bool confirmPickup(String orderId, String code) {
    final o = order(orderId)!;
    if (o.status != OrderStatus.ready || !OrderRules.codeMatches(o, code)) return false;
    o.status = OrderStatus.pickedUp;
    o.history[OrderStatus.pickedUp] = _now();
    notifyListeners();
    return true;
  }

  @override
  void setItemAvailable(String itemId, bool available) {
    menuItem(itemId)!.isAvailable = available;
    notifyListeners();
  }

  @override
  void setStoreOpen(String storeId, bool open) {
    store(storeId)!.isOpen = open;
    notifyListeners();
  }
}
