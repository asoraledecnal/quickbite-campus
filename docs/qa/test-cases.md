# Manual test cases — QuickBite Campus v0.1

Format from the `qa-test-planner` skill. Priority: **P0** critical, **P1** high, **P2** medium.
"Auto" = also covered by an automated test (`test/order_rules_test.dart` = R, `test/widget_test.dart` = W).

Common preconditions unless stated: fresh app start (seed data), Chrome at 360×800, not signed in.

## Index

| ID | Title | Pri | Type | Auto |
|---|---|---|---|---|
| TC-AUTH-001 | Sign in with an existing account | P0 | Functional | W |
| TC-AUTH-002 | Sign in with an empty or invalid email | P1 | Negative | |
| TC-AUTH-003 | Sign in with an empty password | P1 | Negative | |
| TC-AUTH-004 | Every user type can be chosen at sign-up and is kept | P1 | Functional | W, R |
| TC-AUTH-005 | Vendor account opens the vendor dashboard | P0 | Functional | W |
| TC-AUTH-007 | Create account: required fields, password match, user type | P0 | Functional | W |
| TC-AUTH-008 | Same email cannot sign up twice; no self-made vendors | P1 | Negative | R |
| TC-AUTH-009 | Wrong password is rejected | P0 | Negative | W, R |
| TC-AUTH-006 | Sign out returns to login | P1 | Functional | |
| TC-HOME-001 | Stall list shows open, busy and closed | P1 | Functional | W |
| TC-HOME-002 | Search by stall and by dish | P2 | Functional | |
| TC-MENU-001 | Sold-out dish cannot be added | P0 | Functional | R, W |
| TC-MENU-002 | Daily limit stops the + button | P1 | Boundary | R |
| TC-MENU-003 | Closed stall menu is read-only | P1 | Functional | |
| TC-MENU-004 | Switching stalls asks before clearing the order | P1 | Functional | |
| TC-MENU-005 | Category filter | P2 | Functional | |
| TC-ORD-001 | Proceed without a pickup slot | P0 | Negative | W |
| TC-ORD-002 | Full slot cannot be selected | P0 | Functional | R |
| TC-ORD-003 | Totals are correct | P0 | Functional | R |
| TC-ORD-004 | Removing the last item shows the empty state | P2 | Functional | |
| TC-ORD-005 | Dish sells out while it is in the order | P0 | Negative | R |
| TC-PAY-001 | Successful mock payment | P0 | Functional | W |
| TC-PAY-002 | Failed mock payment keeps the order | P0 | Negative | R |
| TC-PAY-003 | DEMO label is always visible on payment | P1 | Compliance | W |
| TC-PAY-004 | Cash at pickup cannot be chosen | P2 | Functional | |
| TC-CONF-001 | Confirmation shows code, QR and details | P0 | Functional | W |
| TC-TRK-001 | Tracking follows vendor updates | P0 | Integration | W |
| TC-TRK-002 | Cancel while "placed" refunds and frees the slot | P0 | Functional | R |
| TC-TRK-003 | No cancel after preparing starts | P0 | Negative | R |
| TC-TRK-004 | Orders tab lists active and past orders | P1 | Functional | |
| TC-VEN-001 | Vendor sees orders by slot and To-cook counts | P0 | Functional | W |
| TC-VEN-002 | Start preparing → Mark ready | P0 | State transition | R, W |
| TC-VEN-003 | Finish a ready order (vendor or customer), no code typed | P0 | Functional | R |
| TC-VEN-004 | Sold-out toggle reaches customers | P0 | Integration | W |
| TC-VEN-005 | Pause orders stops new orders | P0 | Functional | R (fixed BUG-001) |
| TC-UI-001 | Screens match hi-fi and design tokens | P1 | UI | |
| TC-UI-002 | Sold-out is not shown by color alone; touch targets ≥ 48 dp | P1 | Accessibility | W (fixed BUG-006) |
| TC-DEV-001 | Every screen works on 8 phone sizes, large font and landscape | P0 | Compatibility | `test/devices` |

---

## Account

### TC-AUTH-001: Sign in with an existing account
**Priority:** P0 · **Type:** Functional · **Time:** 2 min
**Objective:** A campus user with an account reaches Home.
**Steps**
1. Open the app. **Expected:** Login screen with logo, email, password, **Sign in**, "New to QuickBite? Create an account", "Try the demo: Customer / Vendor", prototype notice. **No user-type chips.**
2. Enter the email and password of an account created in TC-AUTH-007 (or tap **Try the demo → Customer**). **Expected:** Password is masked; eye icon shows it.
3. Tap **Sign in**. **Expected:** Home with "Good morning/afternoon/evening, <first name>" and the stall list.

### TC-AUTH-002: Sign in with an empty or invalid email
**Priority:** P1 · **Type:** Negative
**Test data:** `""`, `juan`, `juan.delacruz` (no @)
1. Leave email empty, enter a password, tap **Sign in**. **Expected:** "Enter your university email."; stays on Login.
2. Type a valid email. **Expected:** The message disappears while typing (no need to press Sign in again).

### TC-AUTH-003: Sign in with an empty password
**Priority:** P1 · **Type:** Negative
1. Enter a valid email, leave password empty, tap **Sign in**. **Expected:** "Enter your password."

### TC-AUTH-004: Every user type can be chosen at sign-up and is kept
**Priority:** P1 · **Type:** Functional (equivalence classes)
1. For each of Student, Faculty, Staff, Guard, Other: create an account with that type. **Expected:** Profile shows that type.
2. Sign out and sign in again. **Expected:** Same type; the login screen never asks for it.

### TC-AUTH-005: Vendor account opens the vendor dashboard
**Priority:** P0 · **Type:** Functional
1. On Login tap **Try the demo → Vendor** (or sign in with a vendor account). **Expected:** Vendor dashboard for "Rice Meals Stall".
2. Try to open `#/home`. **Expected:** Redirected back to `/vendor`.

### TC-AUTH-007: Create account
**Priority:** P0 · **Type:** Functional
1. Login → **Create an account**. **Expected:** Fields: Full name, University email, Password, Confirm password; user-type chips (Student, Faculty, Staff, Guard, Other — no Vendor); note "Vendor accounts are set up by the QuickBite team".
2. Tap **Create account** with everything empty. **Expected:** "Enter your name.", "Enter your university email.", "Use at least 8 characters.", "Choose what you are on campus."
3. Fill all fields, confirm with a different password. **Expected:** "Passwords do not match."
4. Fix the confirm password, choose **Guard**, tap **Create account**. **Expected:** Home opens greeting you by first name; Profile shows your full name, email and "Guard".

### TC-AUTH-008: Same email cannot sign up twice
**Priority:** P1 · **Type:** Negative
1. Create an account, sign out, create another with the same email (any case). **Expected:** "An account with this email already exists. Sign in instead."

### TC-AUTH-009: Wrong password is rejected
**Priority:** P0 · **Type:** Negative
1. Sign in with a known email and a wrong password. **Expected:** "Wrong email or password." (does not say which one is wrong).

### TC-AUTH-006: Sign out returns to login
**Priority:** P1 · **Type:** Functional
**Precondition:** Signed in as customer with 1 item in the order.
1. Profile → **Sign out**. **Expected:** Login screen.
2. Sign in again. **Expected:** The order is empty (cart cleared on sign out).

## Browse

### TC-HOME-001: Stall list shows open, busy and closed
**Priority:** P1 · **Type:** Functional
1. Sign in as customer. **Expected:** 4 stalls. Rice Meals, Silog Corner, Snacks & Drinks show a green "Open · N dishes" badge or an amber "Busy" badge; "Pancit & Noodles" is dimmed with a grey "Closed now" badge and "Opens 10:00 AM".
2. Tap **Pancit & Noodles**. **Expected:** Menu opens (see TC-MENU-003).

### TC-HOME-002: Search by stall and by dish
**Priority:** P2 · **Type:** Functional
**Test data:** `silog`, `adobo`, `ADOBO`, `pizza`
1. Type `silog`. **Expected:** Only Silog Corner.
2. Type `adobo` then `ADOBO`. **Expected:** Rice Meals Stall both times (search ignores case).
3. Type `pizza`. **Expected:** "No stall or dish matches "pizza"."
4. Clear the field. **Expected:** All 4 stalls and the "Order before your break" notice return.

## Menu

### TC-MENU-001: Sold-out dish cannot be added
**Priority:** P0 · **Type:** Functional
1. Open Rice Meals Stall. **Expected:** "Tortang talong with rice" has a dimmed tile, grey text, "Sold out" badge with a block icon, and **no** add button.
2. Tap anywhere on that row. **Expected:** Nothing is added; no "View order" bar appears.

### TC-MENU-002: Daily limit stops the + button
**Priority:** P1 · **Type:** Boundary
**Precondition:** "Pork sinigang with rice" shows "2 left".
1. Tap **+** on Pork sinigang. **Expected:** Stepper shows 1.
2. Tap **+** again. **Expected:** Stepper shows 2; the + button is disabled.
3. Try tapping the disabled +. **Expected:** Count stays 2.

### TC-MENU-003: Closed stall menu is read-only
**Priority:** P1 · **Type:** Functional
1. Open Pancit & Noodles. **Expected:** "Closed now. Opens 10:00 AM." and a notice "you can look at the menu but not order". No add buttons on any dish.

### TC-MENU-004: Switching stalls asks before clearing the order
**Priority:** P1 · **Type:** Functional
1. Add Chicken adobo at Rice Meals Stall. Go back, open Silog Corner, tap **+** on Tapsilog. **Expected:** Dialog "Start a new order?" naming Rice Meals Stall.
2. Tap **Keep it**. **Expected:** Nothing changes; order still has Chicken adobo.
3. Tap **+** again, then **Start new**. **Expected:** Order now has only Tapsilog (1); "View order" shows ₱75.

### TC-MENU-005: Category filter
**Priority:** P2 · **Type:** Functional
1. On Rice Meals Stall tap **Drinks**. **Expected:** Only Bottled water. Tap **All**: all 7 dishes.

## Checkout

### TC-ORD-001: Proceed without a pickup slot
**Priority:** P0 · **Type:** Negative
**Precondition:** 1 item in the order, no slot selected.
1. Tap **View order**, then **Proceed to pay**. **Expected:** Message "Choose a pickup time."; stays on Order details.

### TC-ORD-002: Full slot cannot be selected
**Priority:** P0 · **Type:** Boundary
1. On Order details look at the first slot. **Expected:** Grey, time struck through, "Full".
2. Tap it. **Expected:** Not selected.
3. Tap a slot with "2 left". **Expected:** Orange border and fill, "2 left · Selected"; the "2 left" text was amber before selecting.

### TC-ORD-003: Totals are correct
**Priority:** P0 · **Type:** Functional
**Test data:** 1 × Chicken adobo (₱75) + 2 × Siomai rice (₱50)
1. Add the items and open Order details. **Expected:** Subtotal ₱175.00, Pickup-slot fee ₱2.00 "(refunded if you cancel)", Total ₱177.00. Button reads "Proceed to pay · ₱177.00".
2. Tap − on Siomai rice. **Expected:** Subtotal ₱125.00, Total ₱127.00.

### TC-ORD-004: Removing the last item shows the empty state
**Priority:** P2 · **Type:** Functional
1. With 1 item, tap the trash icon. **Expected:** "Your order is empty" with a **Browse stalls** button that goes Home.

### TC-ORD-005: Dish sells out while it is in the order
**Priority:** P0 · **Type:** Negative (needs 2 tabs: customer + vendor)
**Note:** v0.1 data is per tab, so run this as the automated test R "item sells out mid-checkout" until there is a shared backend.
1. Customer: add Chicken adobo, select a slot. Vendor: turn Chicken adobo off. Customer: tap **Pay**. **Expected:** "Payment did not go through" screen with "Sold out now: Chicken adobo with rice…"; no order created; slot count unchanged.

## Payment (mock)

### TC-PAY-001: Successful mock payment
**Priority:** P0 · **Type:** Functional
1. From a valid order, tap **Proceed to pay**. **Expected:** Payment screen, amount ₱177.00, stall and pickup time, GCash selected.
2. Select **Maya**, then tap **Pay ₱177.00**. **Expected:** Button shows "Waiting for Maya…" with a spinner for about 1 s, then Order confirmed.

### TC-PAY-002: Failed mock payment keeps the order
**Priority:** P0 · **Type:** Negative
1. On Payment, turn on **Simulate a failed payment**, tap **Pay**. **Expected:** "Payment did not go through", amount and method shown, **Try again** and **Back to my order** buttons.
2. Tap **Back to my order**. **Expected:** Same items and slot are still there.
3. Pay again (switch is now off). **Expected:** Order confirmed.

### TC-PAY-003: DEMO label is always visible on payment
**Priority:** P1 · **Type:** Compliance
1. Check the Payment screen and the failed-payment screen. **Expected:** "DEMO" tag in the app bar on both, and the notice "Demo — no real money … Do not enter a real PIN." No field asks for a PIN, card or OTP.

### TC-PAY-004: Cash at pickup cannot be chosen
**Priority:** P2 · **Type:** Functional
1. Tap **Cash at pickup**. **Expected:** Not selected; shows "Not available in this prototype" and is dimmed.

## After ordering

### TC-CONF-001: Confirmation shows code, QR and details
**Priority:** P0 · **Type:** Functional
1. Complete TC-PAY-001. **Expected:** Green check, "Order confirmed!", QR code, code in the format `QB-####`, stall, pickup time, "₱177.00 · Maya".
2. Scan the QR with any phone QR reader. **Expected:** It reads the same code text.
3. Tap **Track my order**. **Expected:** Tracking screen for that code.

### TC-TRK-001: Tracking follows vendor updates
**Priority:** P0 · **Type:** Integration
**Note:** Needs a shared backend for two devices. In v0.1 use the automated test W, or sign out and sign in as vendor in the same tab.
1. Place an order; open tracking. **Expected:** Banner "Order received", step 1 green.
2. Vendor taps **Start preparing** then **Mark ready**. **Expected:** Banner turns gold "Ready for pickup" with the stall and code; steps 1–2 green, step 3 gold.

### TC-TRK-002: Cancel while "placed" refunds and frees the slot
**Priority:** P0 · **Type:** Functional
1. On a new order's tracking screen tap **Cancel order**. **Expected:** Dialog says you get the full total back, including the pickup-slot fee.
2. Tap **Cancel order**. **Expected:** Grey "Cancelled" banner, "₱177.00 refunded to Maya (demo)", no status steps, no cancel button.
3. Go back to the stall's Order details. **Expected:** That slot's "N left" went up by 1.

### TC-TRK-003: No cancel after preparing starts
**Priority:** P0 · **Type:** Negative
1. Vendor taps **Start preparing** on the order. Customer opens tracking. **Expected:** No **Cancel order** button.

### TC-TRK-004: Orders tab lists active and past orders
**Priority:** P1 · **Type:** Functional
1. With no orders, open **Orders**. **Expected:** "No orders yet".
2. Place 2 orders and cancel 1. **Expected:** "Active" has 1 with a status badge; "Past" has the cancelled one. Tapping opens tracking.

## Vendor

### TC-VEN-001: Vendor sees orders by slot and To-cook counts
**Priority:** P0 · **Type:** Functional
1. Sign in as vendor. **Expected:** Seed orders QB-4823 (Preparing), QB-4826 (New), QB-4830 (New) grouped under their slot times, each slot showing "N / 8 booked".
2. Check the first slot's "To cook" box. **Expected:** Counts add up across New and Preparing orders in that slot (e.g. Chicken adobo ×2, Pork sinigang ×1, Siomai rice ×1).

### TC-VEN-002: Start preparing → Mark ready
**Priority:** P0 · **Type:** State transition
1. On QB-4826 tap **Start preparing**. **Expected:** Badge "Preparing", button changes to **Mark ready**; "To prepare" count unchanged.
2. Tap **Mark ready**. **Expected:** Gold "Ready" badge, **Picked up** button; "Ready" stat +1; QB-4826's dishes leave the To-cook box.

### TC-VEN-003: Finish a ready order (vendor or customer), no code typed
**Priority:** P0 · **Type:** Functional
Changed in v0.3.3: nobody types the pickup code any more.
1. On a Ready order tap **Picked up**. **Expected:** pop-up "QB-4826 picked up?" with **Not yet** / **Yes, picked up**; no text field.
2. Tap **Not yet**. **Expected:** order stays Ready.
3. Tap **Picked up** → **Yes, picked up**. **Expected:** "QB-4826 picked up."; the order moves to Done today; the customer's tracking shows "Picked up".
4. Customer side: on another Ready order, Order tracking shows **I got my food**. Tap it → **Yes, I got it**. **Expected:** status "Picked up"; the vendor's list moves the order to Done today.
5. The **I got my food** button does not show while the order is New or Preparing.

### TC-VEN-004: Sold-out toggle reaches customers
**Priority:** P0 · **Type:** Integration
1. Vendor → **Menu & stock** → turn off Chicken adobo. **Expected:** Label "Sold out — hidden from orders".
2. Sign out, sign in as customer, open Rice Meals Stall. **Expected:** Chicken adobo shows "Sold out" with no add button.

### TC-VEN-005: Pause orders stops new orders
**Priority:** P0 · **Type:** Functional
1. Customer: add a dish and select a slot (stay on Order details).
2. Vendor: turn **Accepting orders** off. **Expected:** Header says "Paused — not taking orders".
3. Customer: pay. **Expected:** Payment blocked with a message that the stall is not taking orders.
**Actual (2026-11-17):** Order is placed. See **BUG-001**.

## Compatibility

### TC-DEV-001: Every screen works on 8 phone sizes
**Priority:** P0 · **Type:** Compatibility · **Automated:** `flutter test test/devices`
Runs login → sign-up → home → menu → order → payment → confirmed → tracking → orders → profile → vendor dashboard → stock on: 320×568, 360×800, 384×854, 390×844, 393×873, 412×915, 360×800 at 130% font, and 800×360 landscape. **Expected:** no overflow or error on any screen; screenshots match the saved ones in `app/test/devices/goldens/`.
**Manual follow-up:** repeat the smoke suite on the Infinix and two other real Android phones.

## UI and accessibility

### TC-UI-001: Screens match hi-fi and design tokens
**Priority:** P1 · **Type:** UI
1. Open each screen next to its PNG in `design/hifi/png/`. **Expected:** Same layout and order of elements; buttons `#C2410C` with white text; Home header `#C2410C`; logo gradient `#FB923C → #EA580C` with navy clock badge; Ready = gold `#F5B800` with dark text; Poppins font.
2. Note any difference as a P3 UI bug with a side-by-side screenshot.

### TC-UI-002: Sold-out not color-only; touch targets ≥ 48 dp
**Priority:** P1 · **Type:** Accessibility
1. View the menu in grayscale (Chrome DevTools → Rendering → Emulate vision deficiency → Achromatopsia). **Expected:** Sold-out items are still clear from the "Sold out" text and block icon.
2. In DevTools, measure add buttons, steppers, slot chips and bottom-nav items. **Expected:** Each tap area is at least 48×48.
3. Turn on a screen reader (TalkBack on Android). **Expected:** Slot chips read their time and "N left" / "Full"; the QR reads "Pickup QR code for QB-####".

## v0.3 additions (Dec 2, 2026)

Build: v0.3.x. Live tests use the Supabase build (`QuickBite-Campus-v0.3.x-supabase-arm64.apk`) on a real Android phone; "Auto" tests run in `test/vendor_menu_test.dart` = V.

| ID | Title | Pri | Type | Auto |
|---|---|---|---|---|
| TC-V3-001 | Sign in with SR-Code or username | P0 | Functional | V |
| TC-V3-002 | Username must be unique and valid | P1 | Negative | V |
| TC-V3-003 | Vendor signs in with the stall name | P2 | Functional | V |
| TC-V3-004 | Stall owner registers a stall | P0 | Functional | V |
| TC-V3-005 | A stall waiting for approval takes no orders | P0 | Negative | V |
| TC-V3-006 | Vendor adds a dish; customers see it | P0 | Functional | V |
| TC-V3-007 | Vendor edits a dish and adds a photo | P0 | Functional | V |
| TC-V3-008 | Vendor deletes a dish | P0 | Functional | V |
| TC-V3-009 | Vendor changes stall name, picture and hours | P1 | Functional | V |
| TC-V3-010 | Live order reaches the database | P0 | Functional (live) | |
| TC-V3-011 | Order status updates on the customer's phone by itself | P0 | Functional (live) | |
| TC-V3-012 | Wrong pickup code: stays open, does not show the right code | P1 | Negative | |
| TC-V3-013 | No internet: clear message, no crash | P1 | Negative | |

### TC-V3-001: Sign in with SR-Code or username
**Priority:** P0 · **Type:** Functional
1. Create an account as Student with SR-Code `23-xxxxx`. Sign out. **Expected:** Back on Login; the field says "Email, SR-Code or username".
2. Type the SR-Code and password, tap **Sign in**. **Expected:** Home opens for that account.
3. Repeat with a wrong password. **Expected:** "Wrong login or password."

### TC-V3-002: Username must be unique and valid
**Priority:** P1 · **Type:** Negative
1. Sign up with a username already used (any letter case). **Expected:** "That username or SR-Code is already used..."
2. Sign up with `a b` or `x@y`. **Expected:** "Use 3 to 30 letters, numbers, dots, dashes or underscores (no spaces)."

### TC-V3-003: Vendor signs in with the stall name
**Priority:** P2 · **Type:** Functional
1. On Login type `Rice Meals Stall` (any case) and the vendor password. **Expected:** Vendor dashboard of Rice Meals Stall.

### TC-V3-004: Stall owner registers a stall
**Priority:** P0 · **Type:** Functional
1. Create an account → **I run a stall**. Fill owner name, email, password, stall name, location, hours. **Expected:** Field labels change to "Your name (owner)", "Email"; hours show "Opens / Closes".
2. Tap **Register my stall**. **Expected (live):** Vendor dashboard with "Waiting for approval". **Expected (demo):** dashboard, stall open right away.
3. As a customer on another phone, open Home. **Expected (live):** the new stall is not listed until the team sets `approved = true`.

### TC-V3-005: A stall waiting for approval takes no orders
**Priority:** P0 · **Type:** Negative
1. With an unapproved stall, try to order from it (e.g. by direct database call). **Expected:** Server refuses: "... is not open on QuickBite yet."

### TC-V3-006: Vendor adds a dish; customers see it
**Priority:** P0 · **Type:** Functional
1. Vendor → Menu & stock → **Add dish**: name, category chip, price 85, no limit → **Add to menu**. **Expected:** "... added to your menu."; dish in the list.
2. Customer opens the stall. **Expected:** the dish shows at ₱85 (live: within a few seconds, no restart).

### TC-V3-007: Vendor edits a dish and adds a photo
**Priority:** P0 · **Type:** Functional
1. Tap a dish → photo area → **Take a photo** (or gallery) → confirm. **Expected:** photo shows in the form.
2. Change the price → **Save changes**. **Expected:** "Changes saved."; new price and photo in the list and on the customer menu.

### TC-V3-008: Vendor deletes a dish
**Priority:** P0 · **Type:** Functional
1. Add a dish, then open it → **Delete dish** → **Delete**. **Expected:** "... deleted."; gone from the vendor list and the customer menu; (live) row erased in `menu_items`.
2. Delete a dish that is in a past order. **Expected:** same for the vendor and customers; the past order still shows the dish name and price.

### TC-V3-009: Vendor changes stall name, picture and hours
**Priority:** P1 · **Type:** Functional
1. Menu & stock → **Edit stall** → new name, picture, hours → **Save**. **Expected:** "Stall saved."; Home shows the new name, picture and hours; pickup slots follow the new hours.
2. Set closing before opening. **Expected:** "Closing time must be after opening time."

### TC-V3-010: Live order reaches the database
**Priority:** P0 · **Type:** Functional (live)
1. As a customer, order 2 dishes, pick a slot, pay (demo). **Expected:** Order confirmed with a QB-#### code.
2. In Supabase, check `orders` and `order_items`. **Expected:** one order with the right customer, role, slot id in Manila time, subtotal, ₱2 fee, payment "succeeded", and the dishes.

### TC-V3-011: Order status updates on the customer's phone by itself
**Priority:** P0 · **Type:** Functional (live)
1. Keep the customer on Order tracking. On the vendor phone tap **Start preparing**. **Expected:** within a few seconds the customer screen shows "Preparing your food" with the time, without any tap.

### TC-V3-012: Wrong pickup code (retired in v0.3.3)
The code is no longer typed; see TC-VEN-003. Kept so the 0.3.0 test run still points somewhere.

### TC-V3-013: No internet
**Priority:** P1 · **Type:** Negative
1. Turn off data and Wi-Fi; try to sign in or sign up. **Expected:** "No internet connection. Check your data or Wi-Fi and try again."; no crash.
2. Open the app offline with a saved login. **Expected:** the app opens (login or loading screen), not a blank screen.
