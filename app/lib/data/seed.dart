/// DEMO CONTENT ONLY. Stall names, dishes and prices are samples for the
/// prototype, not real vendor data. Replace when real stalls sign up.
library;

import '../domain/models.dart';

const kSlotMinutes = 10;
const kSlotCapacity = 8; // PLACEHOLDER: team still to decide orders per slot.

List<Store> seedStores() => [
      Store(id: 's1', name: 'Rice Meals Stall', location: 'Main canteen', opensAt: 7 * 60, closesAt: 17 * 60, icon: StoreIcon.riceBowl),
      Store(id: 's2', name: 'Silog Corner', location: 'Main canteen', opensAt: 6 * 60, closesAt: 14 * 60, icon: StoreIcon.egg),
      Store(id: 's3', name: 'Snacks & Drinks', location: 'Main canteen', opensAt: 7 * 60, closesAt: 18 * 60, icon: StoreIcon.cafe),
      Store(id: 's4', name: 'Pancit & Noodles', location: 'Main canteen', opensAt: 10 * 60, closesAt: 16 * 60, icon: StoreIcon.noodles, isOpen: false),
    ];

List<MenuItem> seedMenu() => [
      // Rice Meals Stall
      MenuItem(id: 'm1', storeId: 's1', name: 'Chicken adobo with rice', category: 'Rice meals', price: 7500),
      MenuItem(id: 'm2', storeId: 's1', name: 'Tortang talong with rice', category: 'Rice meals', price: 5500, isAvailable: false),
      MenuItem(id: 'm3', storeId: 's1', name: 'Siomai rice (4 pcs)', category: 'Rice meals', price: 5000),
      MenuItem(id: 'm4', storeId: 's1', name: 'Pork sinigang with rice', category: 'Rice meals', price: 8000, dailyLimit: 20, soldToday: 18),
      MenuItem(id: 'm5', storeId: 's1', name: 'Fried chicken with rice', category: 'Rice meals', price: 7000),
      MenuItem(id: 'm6', storeId: 's1', name: 'Extra rice', category: 'Sides', price: 1500),
      MenuItem(id: 'm7', storeId: 's1', name: 'Bottled water', category: 'Drinks', price: 2000),
      // Silog Corner
      MenuItem(id: 'm8', storeId: 's2', name: 'Tapsilog', category: 'Silog', price: 7500),
      MenuItem(id: 'm9', storeId: 's2', name: 'Longsilog', category: 'Silog', price: 6500),
      MenuItem(id: 'm10', storeId: 's2', name: 'Tocilog', category: 'Silog', price: 6500, dailyLimit: 15, soldToday: 13),
      MenuItem(id: 'm11', storeId: 's2', name: 'Hotsilog', category: 'Silog', price: 5500),
      MenuItem(id: 'm12', storeId: 's2', name: 'Iced tea', category: 'Drinks', price: 2500),
      // Snacks & Drinks
      MenuItem(id: 'm13', storeId: 's3', name: 'Turon (2 pcs)', category: 'Snacks', price: 2500),
      MenuItem(id: 'm14', storeId: 's3', name: 'Banana cue', category: 'Snacks', price: 2000),
      MenuItem(id: 'm15', storeId: 's3', name: 'Ham and cheese sandwich', category: 'Snacks', price: 4500),
      MenuItem(id: 'm16', storeId: 's3', name: 'Iced coffee', category: 'Drinks', price: 5500),
      MenuItem(id: 'm17', storeId: 's3', name: 'Buko juice', category: 'Drinks', price: 3500, isAvailable: false),
      // Pancit & Noodles
      MenuItem(id: 'm18', storeId: 's4', name: 'Pancit canton', category: 'Noodles', price: 6000),
      MenuItem(id: 'm19', storeId: 's4', name: 'Pancit bihon', category: 'Noodles', price: 6000),
      MenuItem(id: 'm20', storeId: 's4', name: 'Lomi', category: 'Noodles', price: 7000),
    ];

/// 10-minute slots inside each stall's opening hours, from the next
/// 10-minute mark until closing. The first six get preset bookings so the
/// demo shows full and nearly full slots.
List<PickupSlot> seedSlots(List<Store> stores, DateTime now) => [
      for (final s in stores) ...seedSlotsFor(s, now, preset: const [8, 4, 6, 2, 0, 1]),
    ];

/// Today's 10-minute slots for one stall, from the next 10-minute mark until
/// closing. [preset] = bookings already made in the first slots (demo).
List<PickupSlot> seedSlotsFor(Store s, DateTime now, {List<int> preset = const []}) {
  final next = DateTime(now.year, now.month, now.day, now.hour, (now.minute ~/ kSlotMinutes) * kSlotMinutes)
      .add(const Duration(minutes: kSlotMinutes));
  final open = DateTime(now.year, now.month, now.day, s.opensAt ~/ 60, s.opensAt % 60);
  final close = DateTime(now.year, now.month, now.day, s.closesAt ~/ 60, s.closesAt % 60);
  var start = next.isAfter(open) ? next : open;
  final slots = <PickupSlot>[];
  var i = 0;
  while (!start.add(const Duration(minutes: kSlotMinutes)).isAfter(close)) {
    slots.add(PickupSlot(
      id: '${s.id}@${start.hour}:${start.minute}',
      storeId: s.id,
      start: start,
      end: start.add(const Duration(minutes: kSlotMinutes)),
      capacity: kSlotCapacity,
      bookedCount: i < preset.length ? preset[i] : 0,
    ));
    start = start.add(const Duration(minutes: kSlotMinutes));
    i++;
  }
  return slots;
}

/// A few orders from other people so the vendor dashboard is not empty.
List<Order> seedOrders(List<PickupSlot> slots, DateTime now) {
  final s1 = slots.where((s) => s.storeId == 's1').toList();
  if (s1.length < 2) return []; // stall closed for the rest of the day
  Order o(String code, String name, UserRole role, int slot, List<OrderItem> items, OrderStatus status) {
    final sub = items.fold(0, (n, i) => n + i.lineTotal);
    final order = Order(
      id: 'seed-$code',
      code: code,
      customerId: 'seed-${name.hashCode}',
      customerName: name,
      customerRole: role,
      storeId: 's1',
      slotId: s1[slot].id,
      items: items,
      subtotal: sub,
      slotFee: 200,
      createdAt: now.subtract(const Duration(minutes: 20)),
      status: status,
    );
    order.history[OrderStatus.placed] = order.createdAt;
    if (status.index >= OrderStatus.preparing.index) {
      order.history[OrderStatus.preparing] = now.subtract(const Duration(minutes: 8));
    }
    return order;
  }

  return [
    o('QB-4823', 'Maria Santos', UserRole.faculty, 0,
        const [OrderItem(menuItemId: 'm4', name: 'Pork sinigang with rice', unitPrice: 8000, quantity: 1), OrderItem(menuItemId: 'm3', name: 'Siomai rice (4 pcs)', unitPrice: 5000, quantity: 1)],
        OrderStatus.preparing),
    o('QB-4826', 'Ramon Cruz', UserRole.guard, 0,
        const [OrderItem(menuItemId: 'm1', name: 'Chicken adobo with rice', unitPrice: 7500, quantity: 2)],
        OrderStatus.placed),
    o('QB-4830', 'Ana Reyes', UserRole.student, 1,
        const [OrderItem(menuItemId: 'm3', name: 'Siomai rice (4 pcs)', unitPrice: 5000, quantity: 2), OrderItem(menuItemId: 'm7', name: 'Bottled water', unitPrice: 2000, quantity: 2)],
        OrderStatus.placed),
  ];
}

/// DEMO ACCOUNTS (test values for the prototype only, in memory).
/// Used by the "Try the demo" buttons on the login screen and by tests.
const kDemoPassword = 'demo1234';
const kDemoCustomerEmail = 'juan.delacruz@g.batstate-u.edu.ph';
const kDemoVendorEmail = 'ricemeals@vendor.quickbite.demo';

List<(AppUser, String)> seedAccounts() => [
      (const AppUser(id: 'u-juan', name: 'Juan Dela Cruz', email: kDemoCustomerEmail, role: UserRole.student, username: '23-00001'), kDemoPassword),
      (const AppUser(id: 'vendor-s1', name: 'Rice Meals Stall', email: kDemoVendorEmail, role: UserRole.vendor, storeId: 's1'), kDemoPassword),
    ];
