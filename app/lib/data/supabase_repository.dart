import 'dart:async';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../domain/models.dart';
import '../domain/order_rules.dart';
import 'repository.dart';
import 'seed.dart' show kSlotMinutes, kSlotCapacity;

/// Supabase backend (database: supabase/schema.sql).
///
/// The screens read synchronously, so this class keeps a local copy of the
/// stalls, menus, slot counts and orders, and reloads it when the database
/// changes (Supabase Realtime). Writes go to the server, which checks the
/// order rules again (place_order, cancel_order, advance_order, confirm_pickup).
class SupabaseRepository extends QuickBiteRepository {
  SupabaseRepository._(this._db, this._now);

  /// Connects to the project. [url] and [anonKey] come from
  /// --dart-define-from-file=env.json (never commit that file).
  /// The clock is always the real time in Manila: the server checks slots
  /// against its own now(), so a demo clock would only cause rejected orders.
  static Future<SupabaseRepository> connect({required String url, required String anonKey}) async {
    await Supabase.initialize(url: url, publishableKey: anonKey);
    return SupabaseRepository._(Supabase.instance.client, () => manila(DateTime.now()));
  }

  /// Philippine time (UTC+8, no daylight saving) as a plain wall-clock
  /// DateTime, whatever time zone the phone or laptop is set to. All times in
  /// this class (now, slots, orders) use it, the same as the server's
  /// "at time zone 'Asia/Manila'".
  static DateTime manila(DateTime instant) {
    final u = instant.toUtc().add(const Duration(hours: 8));
    return DateTime(u.year, u.month, u.day, u.hour, u.minute, u.second, u.millisecond);
  }

  /// The real moment of a Manila wall-clock time (for sending to the server).
  static DateTime fromManila(DateTime wall) =>
      DateTime.utc(wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second).subtract(const Duration(hours: 8));

  final SupabaseClient _db;
  final DateTime Function() _now;

  List<Store> _stores = [];
  List<MenuItem> _menu = [];
  List<Order> _orders = [];
  Map<String, int> _slotCounts = {};
  final Map<String, PickupSlot> _slotCache = {};
  AppUser? _user;
  RealtimeChannel? _channel;
  Timer? _debounce;

  @override
  DateTime now() => _now();

  @override
  AppUser? get restoredUser => _user;

  // ---------------- startup and live updates ----------------

  @override
  Future<void> init() async {
    if (_db.auth.currentSession != null) {
      // Offline at startup: open on the login screen instead of a blank app.
      try {
        _user = await _loadProfile();
      } catch (_) {
        _user = null;
      }
    }
    if (_user != null) await _reload();
    _channel = _db
        .channel('quickbite-live')
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'stores', callback: (_) => _scheduleReload())
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'menu_items', callback: (_) => _scheduleReload())
        .onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'orders', callback: (_) => _scheduleReload())
        .subscribe();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    if (_channel != null) _db.removeChannel(_channel!);
    super.dispose();
  }

  void _scheduleReload() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _reload());
  }

  Future<void> _reload() async {
    if (_db.auth.currentSession == null) return;
    try {
      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        // Note: order() is DESCENDING unless ascending: true is given.
        _db.from('stores').select().order('name', ascending: true),
        _db.from('menu_items').select().order('category', ascending: true).order('name', ascending: true),
        _db.rpc('stock_today'),
        _db.rpc('slot_counts'),
        // Last 30 days is enough for the Orders tab and the vendor's day.
        _db
            .from('orders')
            .select('*, order_items(*)')
            .gte('created_at', DateTime.now().toUtc().subtract(const Duration(days: 30)).toIso8601String())
            .order('created_at', ascending: true),
      ]);
      final sold = {
        for (final r in (results[2] as List)) r['menu_item_id'] as String: (r['sold'] as num).toInt(),
      };
      _stores = [for (final r in results[0] as List) _storeFrom(r)];
      _menu = [for (final r in results[1] as List) _menuFrom(r, sold[r['id']] ?? 0)];
      _slotCounts = {
        for (final r in (results[3] as List)) r['slot_id'] as String: (r['booked'] as num).toInt(),
      };
      for (final s in _slotCache.values) {
        s.bookedCount = _slotCounts[s.id] ?? 0;
      }
      _orders = [for (final r in results[4] as List) _orderFrom(r)];
      notifyListeners();
    } catch (_) {
      // Offline or a brief network error: keep showing the last data.
    }
  }

  // ---------------- accounts ----------------

  @override
  AppUser? signIn(String email, String password) =>
      throw UnsupportedError('Use signInAsync with the Supabase backend.');

  @override
  AppUser createAccount({required String name, required String email, required String password, required UserRole role, String? username}) =>
      throw UnsupportedError('Use createAccountAsync with the Supabase backend.');

  @override
  Future<AppUser?> signInAsync(String login, String password) async {
    var email = login.trim();
    if (!email.contains('@')) {
      // Username, SR-Code or stall name: the server finds the account's email
      // (email_for_login in schema.sql). Unknown = same answer as a wrong password.
      try {
        final found = await _db.rpc('email_for_login', params: {'p_login': email}) as String?;
        if (found == null) return null;
        email = found;
      } catch (e) {
        throw OrderRuleException('No internet connection. Check your data or Wi-Fi and try again.');
      }
    }
    try {
      await _db.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (e) {
      if (_isNetwork(e)) throw OrderRuleException('No internet connection. Check your data or Wi-Fi and try again.');
      if (e.message.toLowerCase().contains('invalid')) return null;
      if (e.message.toLowerCase().contains('confirm')) {
        throw OrderRuleException('Please confirm your email first. Check your inbox for the link.');
      }
      throw OrderRuleException('Could not sign in: ${e.message}');
    } catch (_) {
      throw OrderRuleException('No internet connection. Try again.');
    }
    try {
      _user = await _loadProfile();
    } catch (_) {
      throw OrderRuleException('Signed in, but your profile did not load. Check your internet and try again.');
    }
    if (_user == null) throw OrderRuleException('This account has no QuickBite profile. Ask the QuickBite team.');
    await _reload();
    return _user;
  }

  @override
  Future<AppUser> createAccountAsync({required String name, required String email, required String password, required UserRole role, String? username}) async {
    if (role == UserRole.vendor || role == UserRole.admin) {
      throw OrderRuleException('Vendor accounts are set up by the QuickBite team.');
    }
    username = await _checkUsernameFree(username);
    final AuthResponse res;
    try {
      res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'name': name.trim(), 'role': role.name, 'username': ?username},
      );
    } on AuthException catch (e) {
      if (_isNetwork(e)) throw OrderRuleException('No internet connection. Check your data or Wi-Fi and try again.');
      if (e.message.toLowerCase().contains('already')) {
        throw OrderRuleException('An account with this email already exists. Sign in instead.');
      }
      throw OrderRuleException('Could not create the account: ${e.message}');
    } catch (_) {
      throw OrderRuleException('No internet connection. Try again.');
    }
    return _afterSignUp(res);
  }

  Future<AppUser> _afterSignUp(AuthResponse res) async {
    if (res.session == null) {
      // "Confirm email" is on in the Supabase project.
      throw OrderRuleException('Account created. Check your email for the confirmation link, then sign in.');
    }
    try {
      _user = await _loadProfile();
    } catch (_) {
      _user = null;
    }
    if (_user == null) {
      throw OrderRuleException('Account created, but your profile did not load. Sign in again.');
    }
    await _reload();
    return _user!;
  }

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
    MenuRules.checkStoreName(stallName);
    MenuRules.checkHours(opensAt, closesAt);
    username = await _checkUsernameFree(username);
    final AuthResponse res;
    try {
      // The database trigger (handle_new_user) makes the stall, not approved yet.
      res = await _db.auth.signUp(email: email.trim(), password: password, data: {
        'name': name.trim(),
        'role': 'vendor',
        'stall_name': stallName.trim(),
        'username': ?username,
        'location': location.trim(),
        'opens_at': opensAt,
        'closes_at': closesAt,
      });
    } on AuthException catch (e) {
      if (_isNetwork(e)) throw OrderRuleException('No internet connection. Check your data or Wi-Fi and try again.');
      if (e.message.toLowerCase().contains('already')) {
        throw OrderRuleException('An account with this email already exists. Sign in instead.');
      }
      throw OrderRuleException('Could not create the account: ${e.message}');
    } catch (_) {
      throw OrderRuleException('No internet connection. Try again.');
    }
    return _afterSignUp(res);
  }

  @override
  Future<void> signOutAsync() async {
    _user = null;
    _orders = [];
    notifyListeners();
    try {
      await _db.auth.signOut();
    } catch (_) {
      // Offline: the saved login is cleared on the phone anyway (local scope).
      await _db.auth.signOut(scope: SignOutScope.local).catchError((_) {});
    }
  }

  /// Network failures also arrive as AuthException (AuthRetryableFetchException
  /// wrapping a SocketException). Show a plain message instead of the raw text.
  static bool _isNetwork(Object e) {
    final t = e.toString();
    return e is AuthRetryableFetchException ||
        t.contains('SocketException') ||
        t.contains('Failed host lookup') ||
        t.contains('ClientException') ||
        t.contains('Connection');
  }

  /// Checks the username format and asks the server whether it is free, so
  /// the vendor or customer gets a clear message before the account is made.
  Future<String?> _checkUsernameFree(String? username) async {
    final u = LoginRules.clean(username);
    if (u == null) return null;
    LoginRules.checkUsername(u);
    final bool free;
    try {
      free = await _db.rpc('username_available', params: {'p_username': u}) as bool;
    } catch (_) {
      throw OrderRuleException('No internet connection. Check your data or Wi-Fi and try again.');
    }
    if (!free) throw OrderRuleException('That username or SR-Code is already used. Choose another one or leave it empty.');
    return u;
  }

  Future<AppUser?> _loadProfile() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final r = await _db.from('profiles').select().eq('id', uid).maybeSingle();
    if (r == null) return null;
    return AppUser(
      id: r['id'] as String,
      name: r['name'] as String,
      email: r['email'] as String,
      role: UserRole.values.byName(r['role'] as String),
      storeId: r['store_id'] as String?,
      username: r['username'] as String?,
    );
  }

  // ---------------- reads (from the local copy) ----------------

  @override
  List<Store> get stores => List.unmodifiable(_stores);

  @override
  Store? store(String id) => _stores.where((s) => s.id == id).firstOrNull;

  @override
  List<MenuItem> menuFor(String storeId) => _menu.where((m) => m.storeId == storeId && !m.archived).toList();

  @override
  MenuItem? menuItem(String id) => _menu.where((m) => m.id == id).firstOrNull;

  /// Slot id: `storeId@yyyy-MM-ddTHH:mm` in Manila time (see [manila]).
  /// The server checks this format and the stall's hours in place_order.
  static String slotIdFor(String storeId, DateTime start) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '$storeId@${start.year}-${two(start.month)}-${two(start.day)}T${two(start.hour)}:${two(start.minute)}';
  }

  /// The next six 10-minute slots inside the stall's opening hours.
  @override
  List<PickupSlot> slotsFor(String storeId) {
    final s = store(storeId);
    if (s == null) return [];
    final now = _now();
    var start = DateTime(now.year, now.month, now.day, now.hour, (now.minute ~/ kSlotMinutes) * kSlotMinutes)
        .add(const Duration(minutes: kSlotMinutes));
    final open = DateTime(now.year, now.month, now.day, s.opensAt ~/ 60, s.opensAt % 60);
    final close = DateTime(now.year, now.month, now.day, s.closesAt ~/ 60, s.closesAt % 60);
    if (start.isBefore(open)) start = open;
    final out = <PickupSlot>[];
    while (out.length < 6 && !start.add(const Duration(minutes: kSlotMinutes)).isAfter(close)) {
      final id = slotIdFor(storeId, start);
      final slot = _slotCache.putIfAbsent(
        id,
        () => PickupSlot(
          id: id,
          storeId: storeId,
          start: start,
          end: start.add(const Duration(minutes: kSlotMinutes)),
          capacity: kSlotCapacity,
        ),
      )..bookedCount = _slotCounts[id] ?? 0;
      out.add(slot);
      start = start.add(const Duration(minutes: kSlotMinutes));
    }
    return out;
  }

  @override
  PickupSlot? slot(String id) {
    final cached = _slotCache[id];
    if (cached != null) return cached;
    // An older order's slot: rebuild it from the id.
    final m = RegExp(r'^(.+)@(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})$').firstMatch(id);
    if (m == null) return null;
    final start = DateTime(int.parse(m[2]!), int.parse(m[3]!), int.parse(m[4]!), int.parse(m[5]!), int.parse(m[6]!));
    return _slotCache[id] = PickupSlot(
      id: id,
      storeId: m[1]!,
      start: start,
      end: start.add(const Duration(minutes: kSlotMinutes)),
      capacity: kSlotCapacity,
      bookedCount: _slotCounts[id] ?? 0,
    );
  }

  @override
  List<Order> ordersForCustomer(String customerId) =>
      _orders.where((o) => o.customerId == customerId).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  List<Order> ordersForStore(String storeId) =>
      _orders.where((o) => o.storeId == storeId).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Order? order(String id) => _orders.where((o) => o.id == id).firstOrNull;

  // ---------------- writes ----------------

  @override
  Order placeOrder({
    required AppUser customer,
    required String storeId,
    required String slotId,
    required List<OrderItem> items,
    required Payment Function(String orderId, int amount) pay,
  }) =>
      throw UnsupportedError('Use placeOrderAsync with the Supabase backend.');

  @override
  Future<Order> placeOrderAsync({
    required AppUser customer,
    required String storeId,
    required String slotId,
    required List<OrderItem> items,
    required Payment Function(String orderId, int amount) pay,
  }) async {
    final s = slot(slotId);
    // Quick check on the phone for clear messages; the server checks again.
    OrderRules.validateCheckout(items: items, store: store(storeId), slot: s, lookup: menuItem, now: _now());
    final payment = pay('pending', OrderRules.subtotal(items) + kPickupSlotFee);
    if (payment.status != PaymentStatus.succeeded) {
      throw OrderRuleException('Payment did not go through. You were not charged.');
    }
    final String id;
    try {
      id = await _db.rpc('place_order', params: {
        'p_store_id': storeId,
        'p_slot_id': slotId,
        'p_slot_start': fromManila(s!.start).toIso8601String(),
        'p_items': [
          for (final i in items) {'menu_item_id': i.menuItemId, 'quantity': i.quantity},
        ],
        'p_method': payment.method.name,
        'p_paid': true,
      }) as String;
    } on PostgrestException catch (e) {
      await _reload();
      throw OrderRuleException(e.message);
    } catch (_) {
      throw OrderRuleException('No internet connection. Your order was not placed.');
    }
    await _reload();
    final o = order(id);
    if (o == null) throw OrderRuleException('The order was saved but could not be loaded. Check the Orders tab.');
    return o;
  }

  /// Runs a server action; on error, reloads so the screen shows the real state.
  void _serverAction(Future<void> Function() action) {
    action().then((_) => _reload(), onError: (_) => _reload());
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
    notifyListeners();
    _serverAction(() => _db.rpc('cancel_order', params: {'p_order': orderId}));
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
    _serverAction(() => _db.rpc('advance_order', params: {'p_order': orderId}));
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
    // The server checks that the caller is this stall's vendor or the customer.
    _serverAction(() => _db.rpc('mark_picked_up', params: {'p_order': orderId}));
  }

  @override
  void setItemAvailable(String itemId, bool available) {
    menuItem(itemId)!.isAvailable = available;
    notifyListeners();
    _serverAction(() => _db.from('menu_items').update({'is_available': available}).eq('id', itemId));
  }

  @override
  void setStoreOpen(String storeId, bool open) {
    store(storeId)!.isOpen = open;
    notifyListeners();
    _serverAction(() => _db.from('stores').update({'is_open': open}).eq('id', storeId));
  }

  // ---------------- vendor: stall and menu ----------------

  @override
  Future<MenuItem> saveMenuItem(MenuItem item) async {
    MenuRules.check(item);
    final isNew = item.id.isEmpty;
    final id = isNew ? 'm-${DateTime.now().microsecondsSinceEpoch}' : item.id;
    final row = {
      'id': id,
      'store_id': item.storeId,
      'name': item.name.trim(),
      'category': item.category.trim(),
      'price': item.price,
      'daily_limit': item.dailyLimit,
      'photo_url': item.photo,
      if (isNew) 'is_available': item.isAvailable,
    };
    try {
      if (isNew) {
        await _db.from('menu_items').insert(row);
      } else {
        await _db.from('menu_items').update(row).eq('id', id);
      }
    } on PostgrestException catch (e) {
      throw OrderRuleException('Could not save the dish: ${e.message}');
    } catch (_) {
      throw OrderRuleException('No internet connection. The dish was not saved.');
    }
    await _reload();
    return menuItem(id) ?? item;
  }

  /// The server decides (delete_menu_item in schema.sql): erase the dish,
  /// or hide it when past orders use it. An erased dish's photo is removed
  /// from Storage too.
  @override
  Future<bool> deleteMenuItem(String itemId) async {
    final photo = menuItem(itemId)?.photo;
    final bool erased;
    try {
      erased = await _db.rpc('delete_menu_item', params: {'p_item': itemId}) as bool;
    } on PostgrestException catch (e) {
      throw OrderRuleException('Could not delete the dish: ${e.message}');
    } catch (_) {
      throw OrderRuleException('No internet connection. The dish was not deleted.');
    }
    if (erased && photo != null) await _deletePhoto(photo);
    await _reload();
    return erased;
  }

  /// Removes a file of the "photos" bucket by its public URL. A failure only
  /// leaves an unused file behind, so it is not shown to the vendor.
  Future<void> _deletePhoto(String url) async {
    const marker = '/storage/v1/object/public/photos/';
    final i = url.indexOf(marker);
    if (i < 0) return;
    try {
      await _db.storage.from('photos').remove([url.substring(i + marker.length)]);
    } catch (_) {}
  }

  @override
  Future<void> updateStore(String storeId, {required String name, String? photo, required int opensAt, required int closesAt}) async {
    MenuRules.checkStoreName(name);
    MenuRules.checkHours(opensAt, closesAt);
    try {
      await _db
          .from('stores')
          .update({'name': name.trim(), 'photo_url': photo, 'opens_at': opensAt, 'closes_at': closesAt}).eq('id', storeId);
    } catch (_) {
      throw OrderRuleException('No internet connection. The stall was not saved.');
    }
    await _reload();
  }

  /// Uploads to the public "photos" bucket, in a folder named after the
  /// stall (the storage policy only lets a vendor write to their own folder).
  @override
  Future<String> uploadPhoto(String storeId, XFile file) async {
    final bytes = await file.readAsBytes();
    final path = '$storeId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    try {
      // upsert stays off: every file name is new, and an upsert would also
      // need a read policy on storage.objects.
      await _db.storage.from('photos').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'image/jpeg'));
    } catch (_) {
      throw OrderRuleException('The photo did not upload. Check your internet and try again.');
    }
    return _db.storage.from('photos').getPublicUrl(path);
  }

  // ---------------- row mapping ----------------

  static Store _storeFrom(Map<String, dynamic> r) => Store(
        id: r['id'] as String,
        name: r['name'] as String,
        location: r['location'] as String,
        opensAt: (r['opens_at'] as num).toInt(),
        closesAt: (r['closes_at'] as num).toInt(),
        icon: StoreIcon.values.asNameMap()[r['icon']] ?? StoreIcon.riceBowl,
        isOpen: r['is_open'] as bool,
        photo: r['photo_url'] as String?,
        approved: (r['approved'] as bool?) ?? true,
      );

  static MenuItem _menuFrom(Map<String, dynamic> r, int sold) => MenuItem(
        id: r['id'] as String,
        storeId: r['store_id'] as String,
        name: r['name'] as String,
        category: r['category'] as String,
        price: (r['price'] as num).toInt(),
        isAvailable: r['is_available'] as bool,
        dailyLimit: (r['daily_limit'] as num?)?.toInt(),
        soldToday: sold,
        photo: r['photo_url'] as String?,
        archived: (r['archived'] as bool?) ?? false,
      );

  static Order _orderFrom(Map<String, dynamic> r) {
    final id = r['id'] as String;
    final subtotal = (r['subtotal'] as num).toInt();
    final fee = (r['slot_fee'] as num).toInt();
    final o = Order(
      id: id,
      code: r['code'] as String,
      customerId: r['customer_id'] as String,
      customerName: r['customer_name'] as String,
      customerRole: UserRole.values.asNameMap()[r['customer_role']] ?? UserRole.other,
      storeId: r['store_id'] as String,
      slotId: r['slot_id'] as String,
      items: [
        for (final i in (r['order_items'] as List? ?? const []))
          OrderItem(
            menuItemId: i['menu_item_id'] as String,
            name: i['name'] as String,
            unitPrice: (i['unit_price'] as num).toInt(),
            quantity: (i['quantity'] as num).toInt(),
          ),
      ],
      subtotal: subtotal,
      slotFee: fee,
      createdAt: manila(DateTime.parse(r['created_at'] as String)),
      status: OrderStatus.values.byName(r['status'] as String),
      payment: Payment(
        id: 'p-$id',
        orderId: id,
        method: PaymentMethod.values.byName(r['payment_method'] as String),
        amount: subtotal + fee,
        status: PaymentStatus.values.byName(r['payment_status'] as String),
        reference: r['payment_ref'] as String,
      ),
    );
    final h = (r['history'] as Map?) ?? const {};
    for (final e in h.entries) {
      final st = OrderStatus.values.asNameMap()[e.key];
      if (st != null) o.history[st] = manila(DateTime.parse(e.value as String));
    }
    return o;
  }
}
