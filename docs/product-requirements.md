# Product requirements

Updated for v0.3 (Dec 2, 2026). What changed since v0.1 is marked **(v0.3)**.

## Users

| Role | Who | Needs |
|---|---|---|
| Customer | Students, faculty, staff, security guards at Alangilan Campus | Know what's available, skip the line, get food on time |
| Vendor | Canteen and campus food stalls | Know demand early, reduce leftovers, get paid, keep their own menu up to date |
| Admin | PreBite Solutions team | Approve new stalls, manage accounts, handle issues |

## User stories

### Customer
- As a customer, I can see the list of stalls (open ones first) so I can choose where to eat.
- As a customer, I can see a stall's menu with photos, available and sold-out items so I don't walk over for nothing.
- As a customer, I can add items to an order and see the total.
- As a customer, I can choose a pickup time slot so my food is ready when I arrive.
- As a customer, I can pay with my phone (GCash / Maya).
- As a customer, I get an order code / QR to show at pickup.
- **(v0.3.3)** As a customer, I can tap "I got my food" once the stall hands me my order, which finishes it.
- As a customer, I can see my order status (received, preparing, ready), and it updates by itself.
- As a customer, I can cancel an order before the vendor starts preparing it, and get any pickup-slot fee back.
- **(v0.3)** As a customer, I can sign in with my email, my SR-Code or a username I chose.

### Vendor
- As a vendor, I can see incoming orders grouped by pickup slot.
- As a vendor, I can see how many of each dish are ordered so I can plan cooking.
- As a vendor, I can mark a dish sold out or available.
- As a vendor, I can mark an order ready, then tap "Picked up" (one confirmation pop-up, no code to type) once the customer has the food.
- **(v0.3)** As a stall owner, I can register my stall in the app; it appears to customers once the QuickBite team approves it.
- **(v0.3)** As a vendor, I can add, edit and delete dishes (name, category, price, daily limit).
- **(v0.3)** As a vendor, I can take or choose a photo of each dish.
- **(v0.3)** As a vendor, I can change my stall's name, picture and opening hours.
- **(v0.3)** As a vendor, I can see today's finished orders (picked up or cancelled).
- **(v0.3)** As a vendor, I can sign in with my email, a username or my stall name.

### Admin
- **(v0.3)** As the QuickBite team, I can approve a new stall before customers see it (in the Supabase dashboard for now).

## Screens

1. **Login**: email, SR-Code or username, and password.
   **Create account**: first choose "Ordering food" or "I run a stall".
   - Ordering food: full name, university email, optional SR-Code / username, password, user type (Student / Faculty / Staff / Guard / Other), chosen once.
   - **(v0.3)** I run a stall: owner name, email, optional username, password, stall name, location on campus, opening hours.
2. **Home**: list of stalls, open ones first, with photos.
3. **Store Menu**: dishes with photo, price and availability.
4. **Order Details**: cart, total, pickup-slot picker.
5. **Payment**: phone payment (demo).
6. **Order Confirmed**: order code and QR.
7. **Order Tracking**: status of the order, live.
8. **Vendor Dashboard**: orders by slot, dish counts, Done today, pause orders.
9. **(v0.3) Menu & stock**: dish list with sold-out switch, Add dish, Edit stall.
10. **(v0.3) Add / Edit dish**: photo (camera or gallery), name, category, price, daily limit, Delete dish.
11. **(v0.3) Edit stall**: picture, name, opening hours.

## MVP scope

In: screens 1–11, one campus (Alangilan), live database (Supabase), demo payment. **Phone only** (Android first): on wider screens the app shows as a phone-width column.

Out for now: delivery to classrooms, multiple campuses, loyalty points, ratings and reviews, real payments, an admin app, QR scanning at pickup, password reset.

## Decisions made (were open questions)

- **University email required?** No. Customers are asked for their university email, but any valid email works, because some guards and canteen staff have none. Stall owners use any email.
- **Who creates vendor accounts?** Stall owners register themselves; the team approves the stall. Self sign-up can never take over an existing stall.
- **Deleting a dish that past orders used:** it leaves every menu, but the record stays so the customers' receipts still work.
- **Pickup slots:** 10 minutes, 8 orders per slot (placeholder until vendors confirm).

## Open questions

- Can a user change their user type later (e.g. a student who becomes staff)? Prototype: no.
- ~~Commission and slot fee~~: decided, 5% commission and ₱2 pickup-slot fee (Dec 2, 2026).
- Payment integration path (GCash / Maya merchant API vs. manual confirmation).
- Vendor requirements: smartphone and stable internet at each stall.
- Refund on cancel: the rule says the pickup-slot fee is refunded; the prototype refunds the full amount because nothing is cooked yet. Confirm.
- What happens to orders nobody picks up after the slot ends.
