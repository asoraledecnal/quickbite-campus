/// Core entities. See docs/data-model.md.
/// Money is stored in centavos (int) to avoid floating-point errors.
library;

enum UserRole { student, faculty, staff, guard, other, vendor, admin }

extension UserRoleLabel on UserRole {
  String get label => switch (this) {
        UserRole.student => 'Student',
        UserRole.faculty => 'Faculty',
        UserRole.staff => 'Staff',
        UserRole.guard => 'Guard',
        UserRole.other => 'Other',
        UserRole.vendor => 'Vendor',
        UserRole.admin => 'Admin',
      };
}

class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.storeId,
    this.username,
  });

  final String id;
  final String name;
  final String email;

  /// Optional short login name: the SR-Code for students (e.g. 23-02199),
  /// a nickname or employee ID for others, any name for vendors.
  final String? username;
  final UserRole role;
  final String? storeId;

  bool get isVendor => role == UserRole.vendor;

  String get firstName => name.split(' ').first;

  /// "Juan D." style short name shown to vendors.
  String get shortName {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) return parts.first;
    return '${parts.first} ${parts.last[0]}.';
  }
}

enum StoreIcon { riceBowl, egg, cafe, noodles }

class Store {
  Store({
    required this.id,
    required this.name,
    required this.location,
    required this.opensAt,
    required this.closesAt,
    required this.icon,
    this.isOpen = true,
    this.photo,
    this.approved = true,
  });

  final String id;

  /// Stall name. The vendor can change it (Edit stall).
  String name;
  final String location;

  /// Minutes after midnight. The vendor can change them (Edit stall).
  int opensAt;
  int closesAt;
  final StoreIcon icon;

  /// Vendor's "Accepting orders" switch.
  bool isOpen;

  /// Stall picture: a web URL (Supabase Storage) or a file path on the
  /// phone (demo data). Null = show the stall icon.
  String? photo;

  /// A stall registered by its owner in the app stays hidden from customers
  /// until the QuickBite team approves it.
  bool approved;

  /// Open for orders at [t]: the vendor switch is on AND [t] is inside
  /// opening hours (BUG-003).
  bool isOpenAt(DateTime t) {
    final m = t.hour * 60 + t.minute;
    return approved && isOpen && m >= opensAt && m < closesAt;
  }

  bool withinHours(DateTime start, DateTime end) {
    final s = start.hour * 60 + start.minute;
    final e = end.hour * 60 + end.minute;
    return s >= opensAt && e <= closesAt;
  }
}

class MenuItem {
  MenuItem({
    required this.id,
    required this.storeId,
    required this.name,
    required this.category,
    required this.price,
    this.isAvailable = true,
    this.dailyLimit,
    this.soldToday = 0,
    this.photo,
    this.archived = false,
  });

  final String id;
  final String storeId;

  // The vendor can edit these (Menu & stock > tap a dish).
  String name;
  String category;
  int price;
  bool isAvailable;
  int? dailyLimit;
  int soldToday;

  /// Food photo: a web URL (Supabase Storage) or a file path on the phone
  /// (demo data). Null = show the dish icon.
  String? photo;

  /// Removed from the menu by the vendor. Kept (not deleted) so past orders
  /// still point to it.
  bool archived;

  int? get remaining =>
      dailyLimit == null ? null : (dailyLimit! - soldToday).clamp(0, dailyLimit!);

  /// Sold out when the vendor turned it off, removed it from the menu, or the
  /// daily limit is reached.
  bool get isSoldOut => archived || !isAvailable || remaining == 0;

  /// "Few left" when 3 or fewer remain.
  bool get isFewLeft => !isSoldOut && remaining != null && remaining! <= 3;
}

class PickupSlot {
  PickupSlot({
    required this.id,
    required this.storeId,
    required this.start,
    required this.end,
    required this.capacity,
    this.bookedCount = 0,
  });

  final String id;
  final String storeId;
  final DateTime start;
  final DateTime end;
  final int capacity;
  int bookedCount;

  int get left => (capacity - bookedCount).clamp(0, capacity);
  bool get isFull => bookedCount >= capacity;
}

class OrderItem {
  const OrderItem({
    required this.menuItemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
  });

  final String menuItemId;
  final String name;
  final int unitPrice;
  final int quantity;

  int get lineTotal => unitPrice * quantity;
}

enum OrderStatus { placed, preparing, ready, pickedUp, cancelled }

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
        OrderStatus.placed => 'Order placed',
        OrderStatus.preparing => 'Preparing',
        OrderStatus.ready => 'Ready for pickup',
        OrderStatus.pickedUp => 'Picked up',
        OrderStatus.cancelled => 'Cancelled',
      };
}

enum PaymentMethod { gcash, maya, cash }

extension PaymentMethodLabel on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.gcash => 'GCash',
        PaymentMethod.maya => 'Maya',
        PaymentMethod.cash => 'Cash',
      };
}

enum PaymentStatus { pending, succeeded, failed, refunded }

class Payment {
  Payment({
    required this.id,
    required this.orderId,
    required this.method,
    required this.amount,
    required this.status,
    required this.reference,
  });

  final String id;
  final String orderId;
  final PaymentMethod method;
  final int amount;
  PaymentStatus status;
  final String reference;
}

class Order {
  Order({
    required this.id,
    required this.code,
    required this.customerId,
    required this.customerName,
    required this.customerRole,
    required this.storeId,
    required this.slotId,
    required this.items,
    required this.subtotal,
    required this.slotFee,
    required this.createdAt,
    this.status = OrderStatus.placed,
    this.payment,
  });

  final String id;
  final String code;
  final String customerId;
  final String customerName;
  final UserRole customerRole;
  final String storeId;
  final String slotId;
  final List<OrderItem> items;
  final int subtotal;
  final int slotFee;
  final DateTime createdAt;
  OrderStatus status;
  Payment? payment;

  /// Time each status was reached, for the tracking timeline.
  final Map<OrderStatus, DateTime> history = {};

  int get total => subtotal + slotFee;
  int get itemCount => items.fold(0, (n, i) => n + i.quantity);
  bool get isActive =>
      status != OrderStatus.pickedUp && status != OrderStatus.cancelled;
}
