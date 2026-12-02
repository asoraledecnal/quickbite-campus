import 'package:material_ui/material_ui.dart' show ChangeNotifier;

import '../data/payment_gateway.dart';
import '../data/repository.dart';
import '../domain/models.dart';
import '../domain/order_rules.dart';

/// The signed-in user and their cart.
class Session extends ChangeNotifier {
  Session(this.repo, this.payments);

  final QuickBiteRepository repo;
  final PaymentGateway payments;

  AppUser? user;

  // Cart: one store at a time.
  String? cartStoreId;
  final Map<String, int> _cart = {};
  String? selectedSlotId;

  bool get signedIn => user != null;

  /// Returns an error message, or null on success.
  String? signIn({required String email, required String password}) {
    final u = repo.signIn(email, password);
    if (u == null) return 'Wrong login or password.';
    user = u;
    notifyListeners();
    return null;
  }

  /// Creates the account (role chosen here) and signs in.
  /// Returns an error message, or null on success.
  String? createAccount({required String name, required String email, required String password, required UserRole role, String? username}) {
    try {
      user = repo.createAccount(name: name, email: email, password: password, role: role, username: username);
    } on OrderRuleException catch (e) {
      return e.message;
    }
    notifyListeners();
    return null;
  }

  /// Async sign-in used by the login screen (works with the demo data and
  /// with Supabase). Returns an error message, or null on success.
  /// [email] may also be a username, SR-Code or stall name.
  Future<String?> signInAsync({required String email, required String password}) async {
    try {
      final u = await repo.signInAsync(email, password);
      if (u == null) return 'Wrong login or password.';
      user = u;
    } on OrderRuleException catch (e) {
      return e.message;
    }
    notifyListeners();
    return null;
  }

  /// Async version of [createAccount] for the sign-up screen.
  Future<String?> createAccountAsync({required String name, required String email, required String password, required UserRole role, String? username}) async {
    try {
      user = await repo.createAccountAsync(name: name, email: email, password: password, role: role, username: username);
    } on OrderRuleException catch (e) {
      return e.message;
    }
    notifyListeners();
    return null;
  }

  /// Registers a stall owner and their new stall, then signs in.
  /// Returns an error message, or null on success.
  Future<String?> createVendorAccountAsync({
    required String name,
    required String email,
    required String password,
    required String stallName,
    required String location,
    required int opensAt,
    required int closesAt,
    String? username,
  }) async {
    try {
      user = await repo.createVendorAccountAsync(
        username: username,
        name: name,
        email: email,
        password: password,
        stallName: stallName,
        location: location,
        opensAt: opensAt,
        closesAt: closesAt,
      );
    } on OrderRuleException catch (e) {
      return e.message;
    }
    notifyListeners();
    return null;
  }

  /// Picks up a saved login (Supabase keeps the session on the phone).
  void restore() {
    final u = repo.restoredUser;
    if (u != null && user == null) {
      user = u;
      notifyListeners();
    }
  }

  /// Signs out on the phone right away; the server sign-out runs after it
  /// (an offline error there is handled in the repository).
  Future<void> signOut() async {
    user = null;
    clearCart();
    try {
      await repo.signOutAsync();
    } catch (_) {
      // Already signed out on this phone.
    }
  }

  // ---- Cart ----

  int quantityOf(String itemId) => _cart[itemId] ?? 0;

  int get cartCount => _cart.values.fold(0, (a, b) => a + b);

  bool get cartIsEmpty => _cart.isEmpty;

  List<OrderItem> get cartItems => [
        for (final e in _cart.entries)
          if (repo.menuItem(e.key) case final m?)
            OrderItem(menuItemId: m.id, name: m.name, unitPrice: m.price, quantity: e.value),
      ];

  int get cartSubtotal => OrderRules.subtotal(cartItems);
  int get cartTotal => cartSubtotal + (cartIsEmpty ? 0 : kPickupSlotFee);

  /// True when adding from [storeId] would replace a cart from another store.
  bool wouldReplaceCart(String storeId) => cartStoreId != null && cartStoreId != storeId && !cartIsEmpty;

  void add(MenuItem item) {
    if (item.isSoldOut) return;
    if (cartStoreId != item.storeId) {
      _cart.clear();
      selectedSlotId = null;
      cartStoreId = item.storeId;
    }
    final next = quantityOf(item.id) + 1;
    if (item.remaining != null && next > item.remaining!) return;
    _cart[item.id] = next;
    notifyListeners();
  }

  void remove(String itemId) {
    final q = quantityOf(itemId);
    if (q <= 1) {
      _cart.remove(itemId);
    } else {
      _cart[itemId] = q - 1;
    }
    if (_cart.isEmpty) {
      cartStoreId = null;
      selectedSlotId = null;
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    cartStoreId = null;
    selectedSlotId = null;
    notifyListeners();
  }

  void selectSlot(String slotId) {
    selectedSlotId = slotId;
    notifyListeners();
  }

  /// Throws [OrderRuleException] when the cart cannot go to payment.
  void checkCart() => OrderRules.validateCheckout(
        items: cartItems,
        store: cartStoreId == null ? null : repo.store(cartStoreId!),
        slot: selectedSlotId == null ? null : repo.slot(selectedSlotId!),
        lookup: repo.menuItem,
        now: repo.now(),
      );

  /// Runs the (mock) payment, then places the order. Returns the order, or
  /// throws [OrderRuleException] when a rule or the payment fails.
  Future<Order> payAndPlace(PaymentMethod method) async {
    checkCart();
    final amount = cartTotal;
    final ok = await payments.authorize(method: method, amount: amount);
    final order = await repo.placeOrderAsync(
      customer: user!,
      storeId: cartStoreId!,
      slotId: selectedSlotId!,
      items: cartItems,
      pay: (orderId, amt) => payments.record(orderId: orderId, method: method, amount: amt, succeeded: ok),
    );
    clearCart();
    return order;
  }
}
