/// All ordering rules live here, not in UI code. See .claude/skills/order-logic.
///
/// Status machine (docs/user-flow.md):
///   placed → preparing → ready → pickedUp
///   placed → cancelled (customer, before preparing)
library;

import 'models.dart';

/// ₱2.00 per order, confirmed by the team on Dec 2, 2026 (docs/business-model.md).
const int kPickupSlotFee = 200;

class OrderRuleException implements Exception {
  OrderRuleException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract final class OrderRules {
  /// Rule 1: a slot cannot accept an order when bookedCount >= capacity.
  static bool slotAcceptsOrder(PickupSlot slot, {DateTime? now}) {
    if (slot.isFull) return false;
    if (now != null && !slot.end.isAfter(now)) return false;
    return true;
  }

  /// Rule 2: an order cannot include an item that is sold out at checkout.
  /// Call at "Proceed to pay" and again at payment.
  /// Returns the names of the problem items (empty when all is fine).
  static List<String> soldOutItems(
    List<OrderItem> items,
    MenuItem? Function(String id) lookup,
  ) {
    final problems = <String>[];
    for (final i in items) {
      final m = lookup(i.menuItemId);
      if (m == null || m.isSoldOut) {
        problems.add(i.name);
      } else if (m.remaining != null && i.quantity > m.remaining!) {
        problems.add('${i.name} (only ${m.remaining} left)');
      }
    }
    return problems;
  }

  /// Throws when the order cannot be placed.
  static void validateCheckout({
    required List<OrderItem> items,
    required Store? store,
    required PickupSlot? slot,
    required MenuItem? Function(String id) lookup,
    required DateTime now,
  }) {
    if (items.isEmpty) throw OrderRuleException('Your order is empty.');
    // BUG-001 / BUG-003: the stall must be taking orders right now.
    if (store == null || !store.isOpenAt(now)) {
      throw OrderRuleException('${store?.name ?? 'This stall'} is not taking orders right now.');
    }
    if (slot == null) throw OrderRuleException('Choose a pickup time.');
    if (!slotAcceptsOrder(slot, now: now)) {
      throw OrderRuleException('That pickup time is full. Choose another one.');
    }
    if (!store.withinHours(slot.start, slot.end)) {
      throw OrderRuleException('That pickup time is outside the stall\'s opening hours.');
    }
    final out = soldOutItems(items, lookup);
    if (out.isNotEmpty) {
      throw OrderRuleException('Sold out now: ${out.join(', ')}. Remove it to continue.');
    }
  }

  static int subtotal(List<OrderItem> items) => items.fold(0, (s, i) => s + i.lineTotal);

  /// Rule 3: customers can cancel only while status is placed.
  static bool customerCanCancel(Order o) => o.status == OrderStatus.placed;

  /// Allowed moves. Vendors move orders forward. Customers can cancel a new
  /// order, and once it is ready they can say they got their food.
  static bool canTransition(OrderStatus from, OrderStatus to, {required bool byVendor}) {
    if (!byVendor) {
      return (from == OrderStatus.placed && to == OrderStatus.cancelled) ||
          (from == OrderStatus.ready && to == OrderStatus.pickedUp);
    }
    return switch ((from, to)) {
      (OrderStatus.placed, OrderStatus.preparing) => true,
      (OrderStatus.preparing, OrderStatus.ready) => true,
      (OrderStatus.ready, OrderStatus.pickedUp) => true,
      _ => false,
    };
  }

  /// Rule 4: a ready order is finished when the vendor taps "Picked up" or the
  /// customer taps "I got my food". Nobody types the code; the customer still
  /// shows it so the vendor hands the food to the right person.

  /// Amount refunded when a customer cancels.
  /// Rule 3 says the slot fee is refunded. Since nothing is cooked yet while
  /// the order is "placed", the demo refunds the full amount.
  /// TEAM TO CONFIRM (see docs/product-requirements.md, Open questions).
  static int refundOnCancel(Order o) => o.total;

  // Rule 5 (unclaimed orders after the slot ends) is NOT implemented:
  // the team has not decided it yet.
}
