# Product requirements

## Users

| Role | Who | Needs |
|---|---|---|
| Customer | Students, faculty, staff, security guards at Alangilan Campus | Know what's available, skip the line, get food on time |
| Vendor | Canteen and campus food stalls | Know demand early, reduce leftovers, get paid |
| Admin | PreBite Solutions team | Onboard vendors, manage accounts, handle issues |

## User stories

### Customer
- As a customer, I can see the list of stalls so I can choose where to eat.
- As a customer, I can see a stall's menu with available and sold-out items so I don't walk over for nothing.
- As a customer, I can add items to an order and see the total.
- As a customer, I can choose a pickup time slot so my food is ready when I arrive.
- As a customer, I can pay with my phone (GCash / Maya).
- As a customer, I get an order code / QR to show at pickup.
- As a customer, I can see my order status (received, preparing, ready).
- As a customer, I can cancel an order before the vendor starts preparing it, and get any pickup-slot fee back.

### Vendor
- As a vendor, I can see incoming orders grouped by pickup slot.
- As a vendor, I can see how many of each dish are ordered so I can plan cooking.
- As a vendor, I can mark a dish sold out or available.
- As a vendor, I can mark an order ready and confirm pickup by scanning or entering the code.

## Screens (low-fidelity prototype)

1. **Login** — email and password only.
   **Create account** — full name, university email, password, and user type (Student / Faculty / Staff / Guard / Other), chosen **once** here. Vendor accounts are set up by the QuickBite team (admin), not through sign-up.
2. **Home** — list of stores
3. **Store Menu** — dishes with price and availability
4. **Order Details** — cart, total, pickup-slot picker
5. **Payment** — phone payment
6. **Order Confirmed** — order code / QR
7. **Order Tracking** — status of the order
8. **Vendor Dashboard** — orders by slot, dish counts, sold-out toggle

## MVP scope

In: screens 1–8, one campus (Alangilan), mocked or sandbox payment. **Phone only** (Android first): on wider screens the app shows as a phone-width column.

Out for now: delivery to classrooms, multiple campuses, loyalty points, ratings and reviews.

## Open questions

- Should sign-up require a `@g.batstate-u.edu.ph` email? Some guards and canteen staff may not have one.
- Can a user change their user type later (e.g. a student who becomes staff)? Prototype: no.

- Final commission rate and pickup-slot fee (see `business-model.md`).
- Payment integration path (GCash / Maya merchant API vs. manual confirmation).
- Vendor requirements: smartphone and stable internet at each stall.
- Pickup slot length and how many orders a stall can take per slot (prototype uses 10 min and 8 orders).
- Refund on cancel: the rule says the pickup-slot fee is refunded; the prototype refunds the full amount because nothing is cooked yet. Confirm.
- What happens to orders nobody picks up after the slot ends.
