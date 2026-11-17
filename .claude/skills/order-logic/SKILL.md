---
name: order-logic
description: Implement and test QuickBite Campus order rules — pickup slot capacity, order status transitions, cancellation, refunds, and sold-out handling. Use when touching ordering behavior.
---

# Order logic

## Status machine

Placed → Preparing → Ready → PickedUp. Placed → Cancelled (customer, before Preparing). See `docs/user-flow.md`.

## Rules to implement

1. A slot cannot accept an order when `booked_count >= capacity`.
2. An order cannot include an item that is sold out at checkout time. Re-check availability at payment.
3. Customers can cancel only while status is Placed. The pickup-slot fee is refunded on cancel.
4. Vendor marks Ready; pickup is confirmed with the order's code / QR.
5. Unclaimed orders after the slot ends: rule still to decide with the team. Ask; don't assume.

## Steps

1. Keep the rules in one module (no logic spread across UI code).
2. Write unit tests for every rule above, including edge cases (last seat in a slot, item sells out mid-checkout).
3. Update `docs/product-requirements.md` when a rule changes.
