---
name: data-model
description: Design or change the QuickBite Campus data model and backend schema (users, stores, menu items, pickup slots, orders, payments). Use before writing backend or data code.
---

# Data model

Source of truth: `docs/data-model.md`. Create it on first use.

## Core entities

- **User:** id, name, role (student | faculty | staff | guard | other | vendor | admin), college/office, contact.
- **Store:** id, name, owner (vendor user), location on campus, open hours, is_open.
- **MenuItem:** id, store_id, name, price (₱), is_available, daily_limit (optional).
- **PickupSlot:** id, store_id, start_time, end_time, capacity, booked_count.
- **Order:** id, customer_id, store_id, slot_id, items[], total, status, pickup_code, created_at.
- **Payment:** id, order_id, method (gcash | maya | cash), amount, status, reference.

## Steps

1. Update `docs/data-model.md` with an ER diagram (Mermaid) and field tables.
2. Write the schema for the chosen backend (Firestore collections + security rules, or Supabase SQL + RLS policies).
3. Add seed data for 2–3 sample stalls for demos.

## Rules

- Customers can only read their own orders. Vendors can only read orders for their own store.
- Never store full payment credentials.
