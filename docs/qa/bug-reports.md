# Bug reports — QuickBite Campus

BUG-001 to 003 were found on 2026-11-17 by code review and **confirmed** with a throwaway probe test. BUG-004 to 006 and the P3 list were found the same day by running the manual test cases in Chrome with Claude in Chrome.

| ID | Title | Severity | Priority | Status |
|---|---|---|---|---|
| BUG-001 | [Checkout] Order is accepted after the vendor pauses the stall | High | P1 | **Fixed** 2026-11-17 |
| BUG-002 | [Payment] Wallet is approved but no order is created when the slot fills during payment | High | P1 | Open — needs backend (hold, then charge) |
| BUG-003 | [Ordering] Stalls take orders after their closing time | Medium | P2 | **Fixed** 2026-11-17 |
| BUG-004 | [Navigation] Order tracking is a dead end: no back arrow, no bottom nav | High | P1 | **Fixed** 2026-11-17 |
| BUG-005 | [Cart] No way back to an unfinished order from Home | Medium | P2 | **Fixed** 2026-11-17 |
| BUG-006 | [Accessibility] Add and back buttons are 40×40, under the 48×48 minimum | Low | P3 | **Fixed** 2026-11-17 |
| BUG-007 | [Account] Sign-out briefly crashes Profile / Orders ("Null check") | Medium | P2 | **Fixed** 2026-11-17 |
| BUG-008 | [UI] Peso sign ₱ missing from the Poppins font | High | P1 | **Fixed** 2026-11-17 |
| BUG-009 | [UI] Unselected chip labels are white on white (menu categories, user type) | High | P1 | **Fixed** 2026-11-17 |

Environment for all: Linux Mint 22.3, Chrome / `flutter test` (Flutter 3.50.0), build `app` v0.1.0+1, seed data.

---

## BUG-001: [Checkout] Order is accepted after the vendor pauses the stall

**Severity:** High · **Priority:** P1 · **Type:** Functional · **Status:** Open · **Test case:** TC-VEN-005

### Description
The vendor's "Accepting orders" switch hides ordering on the menu screen only. A customer who already has items and a slot can still pay, and the order is created for a stall that said it is not taking orders.

### Steps to reproduce
1. Customer: add Chicken adobo at Rice Meals Stall, open Order details, pick a slot.
2. Vendor: turn **Accepting orders** off.
3. Customer: **Proceed to pay** → **Pay**.

### Expected
Payment is blocked: "Rice Meals Stall is not taking orders right now."

### Actual
Order confirmed; it appears in the vendor's list.

### Evidence
Probe: `PROBE A: order placed while paused = true`

### Cause
`OrderRules.validateCheckout` checks items and the slot but not `Store.isOpen`.

### Suggested fix
Pass the store into `validateCheckout` and throw when `!store.isOpen`. Add a rule test.

---

## BUG-002: [Payment] Wallet is approved but no order is created when the slot fills during payment

**Severity:** High (Critical once real payments are on) · **Priority:** P1 · **Type:** Functional / Payment · **Status:** Open · **Test case:** TC-PAY-001, exploratory charter 1

### Description
`Session.payAndPlace` checks the order, **then** asks the wallet to approve the payment, **then** checks the order again and books the slot. If another person takes the last place in the slot while the wallet is approving, the second check fails: the wallet has already approved the money, but no order is created and nothing is refunded. The screen then says "Payment did not go through. That pickup time is full", which is wrong — the payment did go through.

### Steps to reproduce
1. Pick a slot with 1 place left.
2. Tap **Pay**; while "Waiting for GCash…" shows, another customer books the same slot.
3. The first payment is approved.

### Expected
The slot place is held **before** charging. If the order still fails, the payment is voided or refunded and the message says so.

### Actual
Wallet approved, no order, no refund, and a misleading "did not go through" message.

### Evidence
Probe: `PROBE B: wallet authorized=true, order failed with: That pickup time is full. Choose another one.`

### Impact
In v0.1 (mock, single device) it is hard to hit. With a real backend and real GCash / Maya it means customers lose money at lunch rush — the exact time the app is for.

### Suggested fix
1. Reserve the slot place (hold for ~5 min) when the customer taps **Pay**.
2. Charge.
3. Confirm the order and turn the hold into a booking; on any failure, release the hold and refund.
Do this on the server (Cloud Function / Postgres function) when the backend is added; record it in `docs/data-model.md`.

---

## BUG-003: [Ordering] Stalls take orders after their closing time

**Severity:** Medium · **Priority:** P2 · **Type:** Functional · **Test case:** TC-HOME-001, exploratory charter 2

### Description
A stall's "open" state is only the vendor's switch. Opening hours are shown ("Open until 5:00 PM") but not used, so after 5:00 PM the stall still shows "Open" and offers pickup slots in the evening.

### Steps to reproduce
1. Run the app after 5:00 PM (or set the demo clock to 7:05 PM).
2. Open Rice Meals Stall.

### Expected
"Closed now. Opens 7:00 AM." No pickup slots after closing time.

### Actual
"Open until 5:00 PM · Next pickup 7:10 PM", and the order can be placed.

### Evidence
Probe: `PROBE C: closes 17:00, isOpen=true, first slot 19:10`. Also visible in the app screenshot taken at 7:10 PM on 2026-11-17.

### Suggested fix
Add `Store.isOpenAt(DateTime)` = vendor switch **and** within `opensAt`–`closesAt`. Use it on Home, the menu and in `validateCheckout`. Generate slots only inside opening hours.

### Note for demos
Until this is fixed, a demo in the evening will show stalls as open after hours. If a panelist asks, it is a known issue (BUG-003).

---

## BUG-004: [Navigation] Order tracking is a dead end: no back arrow, no bottom nav

**Severity:** High · **Priority:** P1 · **Type:** Functional / UX · **Status:** Open · **Found in:** TC-TRK-002 (Chrome run)

### Description
"Track my order" replaces the whole screen stack (`context.go`), and the tracking route sits outside the tab shell. The tracking screen therefore has no back arrow and no bottom navigation. After cancelling, the screen has **no buttons at all**. The only way out is the browser / Android Back button, which on Android would close the app. Going Back also lands on "Order confirmed!" for an order that is already cancelled.

### Steps to reproduce
1. Place an order → **Track my order**.
2. Look for a way to Home or Orders. **Cancel order** → confirm.

### Expected
Back arrow (to Orders) and/or the bottom nav on tracking. After cancel, a "Back to home" or "Order again" button. Back never shows a stale "Order confirmed!".

### Actual
No in-app way out. Browser Back shows "Order confirmed!" for the cancelled order QB-4821.

### Evidence
Chrome run 2026-11-17, orders QB-4821 (cancelled) and QB-4822.

### Suggested fix
From the confirmation screen, go to `/orders` first and then push `/orders/:id` (or move the tracking route inside the Orders branch of the shell). Replace the confirmation screen in history so Back doesn't return to it.

---

## BUG-005: [Cart] No way back to an unfinished order from Home

**Severity:** Medium · **Priority:** P2 · **Type:** UX · **Status:** Open · **Found in:** TC-AUTH-006 setup (Chrome run)

### Description
The "View order" bar shows only on the stall's own menu. On Home, Orders and Profile there is no cart badge or bar, so a user who goes back to Home has to remember which stall they ordered from to reach their order.

### Steps to reproduce
1. Add Bottled water at Rice Meals Stall. 2. Tap Back to Home.

### Expected
A "View order · 1 item · ₱20" bar above the bottom nav (or a badge) on every customer tab.

### Actual
Nothing shows the open order.

### Suggested fix
Show the same cart bar in the customer shell (`_CustomerShell`) when the cart is not empty.

---

## BUG-006: [Accessibility] Add and back buttons are 40×40, under the 48×48 minimum

**Severity:** Low · **Priority:** P3 · **Type:** Accessibility · **Status:** Open · **Found in:** TC-UI-002 (Chrome run)

### Description
With Flutter's accessibility tree on, the add buttons ("Add Chicken adobo with rice", …) and the Back button measure 40×40. `docs/design-system.md` requires 48×48. Flutter shrinks tap targets by default on desktop and web; on Android it pads them to 48, so the phone may be fine, but nothing in the theme guarantees it.

### Evidence
`flt-semantics` sizes on the Rice Meals menu: `40x40 Back`, `40x40 Add Chicken adobo with rice` (and 5 more).

### Suggested fix
In `buildAppTheme()`, set `materialTapTargetSize: MaterialTapTargetSize.padded` and `visualDensity: VisualDensity.standard`. Re-measure on web and on the Infinix phone.

---

## Minor findings (P3, no separate report)

| # | Where | Finding |
|---|---|---|
| M1 | Login | "Enter your university email." stays visible after the email is fixed. **Fixed:** forms re-check as you type after the first submit. |
| M2 | Login / Home | Display name guessed from the email. **Fixed:** name is entered at Create account. |
| M3 | Home search | "1 stalls". **Fixed.** |
| M4 | Closed stall menu | Green "Available" badges on a closed stall. **Fixed:** hidden while the stall can't take orders. |
| M5 | Orders tab (customer) | Customer saw the vendor word "New". **Fixed:** "Order placed". |
| M6 | Vendor dashboard | First slot shows "8 / 8 booked" but lists 2 orders (seed presets the count). **Open**, demo-data only. |
| M7 | Wide screens | Layout stretched edge to edge. **Fixed:** the app is a phone-width (max 480 dp) column on wider screens. |

---

## BUG-007: [Account] Sign-out briefly crashes Profile / Orders

**Severity:** Medium · **Priority:** P2 · **Status:** Fixed 2026-11-17 · **Found by:** automated widget test (create-account flow)

Signing out cleared the user before the app moved to Login. Profile and Orders rebuilt for one frame with no user and threw "Null check operator used on a null value" (a red error box in debug, a grey flash in release). **Fix:** both screens show nothing while signing out.

---

## BUG-008: [UI] Peso sign ₱ missing from the Poppins font

**Severity:** High · **Priority:** P1 · **Status:** Fixed 2026-11-17 · **Found by:** phone-model screenshot test

Poppins does not contain U+20B1 (₱); checked with `fc-query`. Every price showed a box in the test screenshots. On a phone it would fall back to whatever system font has ₱ (or a box on devices without one), so prices mixed two fonts. **Fix:** bundled Noto Sans (OFL) as `fontFamilyFallback` for all text styles; ₱ now renders the same on every device.

---

## BUG-009: [UI] Unselected chip labels are white on white

**Severity:** High · **Priority:** P1 · **Status:** Fixed 2026-11-17 · **Found by:** phone-model screenshot test

Menu categories ("Rice meals", "Sides", "Drinks") and the user-type chips on Create account had invisible labels on all 8 phone sizes. Theme-level chip label colors are not applied by `ChoiceChip` in Flutter 3.50. **Fix:** new `AppChoiceChip` widget sets label and background colors per selected state.
