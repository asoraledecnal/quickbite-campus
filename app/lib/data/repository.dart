import 'package:image_picker/image_picker.dart' show XFile;
import 'package:material_ui/material_ui.dart' show ChangeNotifier;

import '../domain/models.dart';
import '../domain/order_rules.dart';
import 'seed.dart';

/// Data access for the app. The UI talks only to this interface.
/// [DemoRepository] (in memory) and SupabaseRepository (supabase_repository.dart)
/// both implement it.
abstract class QuickBiteRepository extends ChangeNotifier {
  /// Current time. Injected so tests and demos can fix the clock.
  DateTime now();

  // ---- Accounts (demo: in memory; real backend: Firebase / Supabase Auth) ----

  /// Returns the user, or null when the login or password is wrong.
  /// [login] is the email, the username (SR-Code for students), or a
  /// vendor's stall name.
  AppUser? signIn(String login, String password);

  /// Creates a customer account. The role is chosen here, once.
  /// Throws [OrderRuleException] when the email or username is already used.
  AppUser createAccount({required String name, required String email, required String password, required UserRole role, String? username});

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
  /// Ready → picked up. [byVendor] false = the customer confirms it.
  /// Throws [OrderRuleException] when the order is not ready.
  void markPickedUp(String orderId, {required bool byVendor});
  void setItemAvailable(String itemId, bool available);
  void setStoreOpen(String storeId, bool open);

  // ---- Vendor: edit the stall and the menu ----

  /// Adds a dish ([MenuItem.id] empty) or saves changes to one. Returns the
  /// saved dish. Throws [OrderRuleException] when a value is not allowed.
  Future<MenuItem> saveMenuItem(MenuItem item);

  /// Deletes a dish. Returns true when it was erased for good. A dish that
  /// past orders still use cannot be erased (their receipts point to it), so
  /// it is hidden from every menu instead and false is returned. Either way
  /// the vendor and the customers no longer see it.
  Future<bool> deleteMenuItem(String itemId);

  /// Changes the stall name, picture and opening hours (minutes after midnight).
  Future<void> updateStore(String storeId, {required String name, String? photo, required int opensAt, required int closesAt});

  /// A stall owner registers: creates a vendor account and a new stall.
  /// Real backend: the stall stays hidden from customers until the QuickBite
  /// team approves it. Demo data: approved right away so it can be tried.
  Future<AppUser> createVendorAccountAsync({
    required String name,
    required String email,
    required String password,
    required String stallName,
    required String location,
    required int opensAt,
    required int closesAt,
    String? username,
  });

  /// True for the in-memory demo (it has the demo accounts and resets on restart).
  bool get isDemo => false;

  /// Saves a photo the vendor took or chose and returns the value to put in
  /// `photo`: a web URL (Supabase Storage) or the file path (demo data).
  Future<String> uploadPhoto(String storeId, XFile file);

  // ---- Async versions, used by Session and the screens ----
  // A server backend (SupabaseRepository) overrides these. The demo version
  // just runs the in-memory methods above, so its behavior is unchanged.

  /// Loads data before the first screen. Demo: nothing to load.
  Future<void> init() async {}

  /// The user restored from a saved login (server backends), or null.
  AppUser? get restoredUser => null;

  Future<AppUser?> signInAsync(String login, String password) async => signIn(login, password);

  Future<AppUser> createAccountAsync({required String name, required String email, required String password, required UserRole role, String? username}) async =>
      createAccount(name: name, email: email, password: password, role: role, username: username);

  Future<void> signOutAsync() async {}

  Future<Order> placeOrderAsync({
    required AppUser customer,
    required String storeId,
    required String slotId,
    required List<OrderItem> items,
    required Payment Function(String orderId, int amount) pay,
  }) async =>
      placeOrder(customer: customer, storeId: storeId, slotId: slotId, items: items, pay: pay);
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
  bool get isDemo => true;

  @override
  AppUser? signIn(String login, String password) {
    final key = login.trim().toLowerCase();
    var a = _accounts[key];
    if (a == null && !key.contains('@')) {
      // Username / SR-Code, then a vendor's stall name (only if one stall has it).
      a = _accounts.values.where((x) => x.$1.username?.toLowerCase() == key).firstOrNull;
      if (a == null) {
        final stalls = _stores.where((s) => s.name.toLowerCase() == key).toList();
        if (stalls.length == 1) a = _accounts.values.where((x) => x.$1.storeId == stalls.first.id).firstOrNull;
      }
    }
    if (a == null || a.$2 != password) return null;
    return a.$1;
  }

  /// Throws when the username has the wrong format or someone has it.
  void _checkUsername(String? username) {
    if (username == null) return;
    LoginRules.checkUsername(username);
    if (_accounts.values.any((x) => x.$1.username?.toLowerCase() == username.toLowerCase())) {
      throw OrderRuleException('That username or SR-Code is already used. Choose another one or leave it empty.');
    }
  }

  @override
  AppUser createAccount({required String name, required String email, required String password, required UserRole role, String? username}) {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw OrderRuleException('An account with this email already exists. Sign in instead.');
    }
    if (role == UserRole.vendor || role == UserRole.admin) {
      throw OrderRuleException('Vendor accounts are set up by the QuickBite team.');
    }
    username = LoginRules.clean(username);
    _checkUsername(username);
    final user = AppUser(id: 'u-$key', name: name.trim(), email: email.trim(), role: role, username: username);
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
  List<MenuItem> menuFor(String storeId) => _menu.where((m) => m.storeId == storeId && !m.archived).toList();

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
  void markPickedUp(String orderId, {required bool byVendor}) {
    final o = order(orderId)!;
    if (!OrderRules.canTransition(o.status, OrderStatus.pickedUp, byVendor: byVendor)) {
      throw OrderRuleException('This order is not ready for pickup.');
    }
    o.status = OrderStatus.pickedUp;
    o.history[OrderStatus.pickedUp] = _now();
    notifyListeners();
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

  int _nextItem = 1;

  @override
  Future<MenuItem> saveMenuItem(MenuItem item) async {
    MenuRules.check(item);
    if (store(item.storeId) == null) throw OrderRuleException('Stall not found.');
    final old = item.id.isEmpty ? null : menuItem(item.id);
    if (old == null) {
      final saved = MenuItem(
        id: 'm-new-${_nextItem++}',
        storeId: item.storeId,
        name: item.name.trim(),
        category: item.category.trim(),
        price: item.price,
        isAvailable: item.isAvailable,
        dailyLimit: item.dailyLimit,
        photo: item.photo,
      );
      _menu.add(saved);
      notifyListeners();
      return saved;
    }
    old
      ..name = item.name.trim()
      ..category = item.category.trim()
      ..price = item.price
      ..dailyLimit = item.dailyLimit
      ..photo = item.photo;
    notifyListeners();
    return old;
  }

  @override
  Future<bool> deleteMenuItem(String itemId) async {
    final usedByOrders = _orders.any((o) => o.items.any((i) => i.menuItemId == itemId));
    if (usedByOrders) {
      menuItem(itemId)!.archived = true;
    } else {
      _menu.removeWhere((m) => m.id == itemId);
    }
    notifyListeners();
    return !usedByOrders;
  }

  @override
  Future<void> updateStore(String storeId, {required String name, String? photo, required int opensAt, required int closesAt}) async {
    MenuRules.checkStoreName(name);
    MenuRules.checkHours(opensAt, closesAt);
    store(storeId)!
      ..name = name.trim()
      ..photo = photo
      ..opensAt = opensAt
      ..closesAt = closesAt;
    // New hours: drop empty slots that no longer fit, add the new ones.
    final fresh = seedSlotsFor(store(storeId)!, _now());
    final keep = {for (final f in fresh) f.id};
    _slots.removeWhere((x) =>
        x.storeId == storeId && !keep.contains(x.id) && x.bookedCount == 0 && !_orders.any((o) => o.slotId == x.id));
    final have = {for (final x in _slots) x.id};
    _slots.addAll(fresh.where((f) => !have.contains(f.id)));
    notifyListeners();
  }

  int _nextStore = 1;

  @override
  Future<AppUser> createVendorAccountAsync({
    required String name,
    required String email,
    required String password,
    required String stallName,
    required String location,
    required int opensAt,
    required int closesAt,
    String? username,
  }) async {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw OrderRuleException('An account with this email already exists. Sign in instead.');
    }
    username = LoginRules.clean(username);
    _checkUsername(username);
    MenuRules.checkStoreName(stallName);
    MenuRules.checkHours(opensAt, closesAt);
    final store = Store(
      id: 's-new-${_nextStore++}',
      name: stallName.trim(),
      location: location.trim().isEmpty ? 'Main canteen' : location.trim(),
      opensAt: opensAt,
      closesAt: closesAt,
      icon: StoreIcon.riceBowl,
    );
    _stores.add(store);
    _slots.addAll(seedSlotsFor(store, _now()));
    final user = AppUser(id: 'u-$key', name: name.trim(), email: email.trim(), role: UserRole.vendor, storeId: store.id, username: username);
    _accounts[key] = (user, password);
    notifyListeners();
    return user;
  }

  /// Demo data: the photo stays on the phone, so the file path is enough.
  @override
  Future<String> uploadPhoto(String storeId, XFile file) async => file.path;
}

/// Usernames: 3 to 30 letters, numbers, dots, dashes or underscores, no
/// spaces and no @ (so they never look like an email). An SR-Code such as
/// 23-02199 fits.
class LoginRules {
  static final _format = RegExp(r'^[A-Za-z0-9._-]{3,30}$');

  /// Trimmed username, or null when empty.
  static String? clean(String? username) {
    final t = username?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  static String? problem(String? username) {
    final t = clean(username);
    if (t == null) return null;
    if (!_format.hasMatch(t)) return 'Use 3 to 30 letters, numbers, dots, dashes or underscores (no spaces).';
    return null;
  }

  static void checkUsername(String username) {
    final p = problem(username);
    if (p != null) throw OrderRuleException(p);
  }
}

/// Checks for what a vendor types in Add dish / Edit stall.
class MenuRules {
  static const maxPrice = 1000000; // ₱10,000.00 in centavos

  static void check(MenuItem m) {
    if (m.name.trim().length < 2) throw OrderRuleException('Enter the name of the dish.');
    if (m.name.trim().length > 60) throw OrderRuleException('Keep the dish name under 60 characters.');
    if (m.category.trim().isEmpty) throw OrderRuleException('Choose or type a category.');
    if (m.price <= 0) throw OrderRuleException('Enter a price above ₱0.');
    if (m.price > maxPrice) throw OrderRuleException('The price looks too high. Check it again.');
    if (m.dailyLimit != null && m.dailyLimit! < 1) throw OrderRuleException('A daily limit must be at least 1, or leave it empty.');
  }

  /// Opening hours: at least one 10-minute slot, inside the same day.
  static void checkHours(int opensAt, int closesAt) {
    if (opensAt < 0 || closesAt > 24 * 60 || closesAt - opensAt < 10) {
      throw OrderRuleException('Closing time must be after opening time.');
    }
  }

  static void checkStoreName(String name) {
    if (name.trim().length < 2) throw OrderRuleException('Enter the stall name.');
    if (name.trim().length > 40) throw OrderRuleException('Keep the stall name under 40 characters.');
  }
}
