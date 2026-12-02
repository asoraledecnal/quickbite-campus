# Test Plan: QuickBite Campus MVP prototype v0.1

> Made with the `qa-test-planner` skill. Related: [test cases](test-cases.md) · [regression suite](regression-suite.md) · [bug reports](bug-reports.md) · [test run 2026-11-17](test-run-2026-11-17.md) · [test run 2026-12-02](test-run-2026-12-02.md)

> **Update for v0.3 (Dec 2, 2026).** The backend, payments-out-of-scope and camera items below were written for v0.1. Since v0.3 the app has a live Supabase backend (sync between phones is now **in scope**), vendor menu editing with photos, stall owner sign-up and login by SR-Code / username. New cases: **TC-V3-001 to 013** in [test-cases.md](test-cases.md#v03-additions-dec-2-2026). Still out of scope: real payments, QR scanning, password reset. Usability / UAT with real users is still pending (see `docs/sdlc.md`).

## Executive summary

- **Product:** QuickBite Campus, a food pre-ordering app for everyone at BatStateU Alangilan (students, faculty, staff, guards). Customers order ahead, pick a pickup slot and pay by phone; vendors see orders early.
- **Build under test:** `app/` v0.1.0+1 (Flutter 3.50), local demo data, mock GCash / Maya.
- **Objectives:**
  1. The customer can go from login to a pickup code without help.
  2. The order rules hold: slot capacity, sold-out items, cancellation, status order.
  3. The vendor can see what to cook, move orders to Ready, and hand them over with the code.
  4. Screens match the hi-fi designs and the design system (`docs/design-system.md`).
- **Key risks:** payment and slot booking getting out of step; stalls taking orders they can't serve (closed, paused, sold out); users not understanding pickup slots.

## Scope

**In scope**

| Area | Screens / logic |
|---|---|
| Account | Login (email + password), Create account (user type chosen here), demo accounts, sign out |
| Browse | Home stall list, search, open / busy / closed states |
| Menu | Categories, Available / Few left / Sold out, add and quantity steppers, one stall per order |
| Checkout | Order details, pickup-slot grid, totals, empty state |
| Payment (mock) | GCash / Maya choice, DEMO label, success, failure |
| After ordering | Confirmation code + QR, Orders list, tracking timeline, cancel |
| Vendor | Orders by slot, To-cook counts, Start preparing → Mark ready → Confirm pickup, pause orders, sold-out toggle |
| Rules | `app/lib/domain/order_rules.dart` rules 1–4 |
| UI / accessibility | Tokens, contrast, sold-out not color-only, 48 dp touch targets |
| Compatibility | 8 phone sizes (320–412 dp wide), 130% font, landscape; phone-width layout on wider screens |

**Out of scope (v0.1)**

- Real backend and sync between two devices (data is in memory on one device).
- Real GCash / Maya payments and refunds.
- QR scanning with the camera (vendor types the code).
- Rule 5, unclaimed orders after the slot ends (team has not decided it).
- Delivery, multiple campuses, ratings, loyalty (out of MVP scope).
- Load and performance testing, security penetration testing.

## Strategy

| Level | How | Who |
|---|---|---|
| Unit (rules) | `flutter test test/order_rules_test.dart` | Developer (CTO) |
| Widget / end-to-end | `flutter test test/widget_test.dart` | Developer |
| Manual functional | Test cases in [test-cases.md](test-cases.md) on Chrome and the Infinix phone | QA (team member who did not build the feature) |
| Visual | Compare app screens with `design/hifi/png/` | CMO / designer |
| Exploratory | 30-min sessions per area, charters in the regression suite | Any team member |
| Usability (later) | 5 campus users + 2 vendors, task-based | Whole team |

Techniques: positive and negative tests, boundary values (last place in a slot, last item before the daily limit), state-transition testing (order status machine), equivalence classes (user roles).

## Environment

| Item | Value |
|---|---|
| Web | Chrome (current stable) on Linux Mint, device toolbar at 360×800 |
| Android | Infinix test phone (Android build pending — Android SDK not installed yet) |
| Build | `flutter build web --release`; run with `flutter run -d chrome` |
| Demo shortcuts | `?demo=customer`, `?demo=vendor` on the web build |
| Data | Seed data in `app/lib/data/seed.dart`: 4 sample stalls (1 closed), sold-out "Tortang talong", "Pork sinigang" with 2 left, slots with 8/8, 4/8, 6/8 booked. Resets on restart |

## Entry criteria

- [x] Requirements in `docs/product-requirements.md`
- [x] Hi-fi designs in `design/hifi/`
- [x] Build compiles; `flutter analyze` clean
- [x] Seed data loaded
- [ ] Android build on the test phone

## Exit criteria (for the class demo)

- [ ] All P0 test cases pass on Chrome
- [ ] 90%+ of P1 test cases pass
- [ ] No open Critical or High bugs, or each one has a written workaround for the demo
- [ ] Smoke suite passes on the build used for the demo

## Risk assessment

| Risk | Probability | Impact | Mitigation |
|---|---|---|---|
| Payment approved but order not created (race with slot filling) | M (with a real backend) | H | BUG-002. Re-check and reserve the slot **before** charging; refund automatically if the order fails |
| Orders accepted by a closed or paused stall | H | H | BUG-001, BUG-003. Check open status and hours in the order rules |
| Demo data resets mid-presentation | M | M | Don't restart the app during the demo; rehearse with `?demo=` links |
| Users misread pickup slots | M | M | Usability test the Order Details screen |
| Vendors lack a phone or stable internet at the stall | Unknown | H | Vendor survey (paper, not digitized). Keep vendor screen simple |
| Final fee and capacity values change | H | L | Values are constants (`kPickupSlotFee`, `kSlotCapacity`); rerun regression after changes |

## Deliverables

- This test plan
- [Manual test cases](test-cases.md) (38 cases, including phone-model compatibility)
- [Regression and smoke suite](regression-suite.md)
- [Bug reports](bug-reports.md)
- Test runs: [A, 2026-11-17](test-run-2026-11-17.md) · [B, after fixes](test-run-2026-11-17-b.md)
