# QuickBite Campus — Flutter app (prototype v0.1)

Flutter 3.50 (stable) · **phone app**, Android first · runs in Chrome for quick demos (as a phone-width column).
**Demo data only:** stalls, dishes, prices and payments are samples. No real money moves. Data resets when the app restarts.

## Run it

```bash
export PATH="$HOME/development/flutter/bin:$PATH"
cd app
flutter pub get
flutter run -d chrome          # quickest way to see it
flutter test                   # 35 tests: rules, flows, 8 phone models
flutter analyze
```

**Demo accounts:** the login screen has **Try the demo → Customer / Vendor**. The demo emails and password are in `lib/data/seed.dart` (test values only).

**Stalls follow opening hours** (7:00 AM – 5:00 PM for most). For an evening demo, start the app at lunchtime:
- web: add `?time=11:30` to the URL (with `?demo=customer` or `?demo=vendor` to skip login)
- Android: `flutter run --dart-define=DEMO_TIME=11:30`

### Phone-model tests

`flutter test test/devices` runs every screen on 8 phone sizes (320×568 up to 412×915, 130% font, landscape) and compares with the screenshots in `test/devices/goldens/`. After an intended UI change: `flutter test test/devices --update-goldens`, then look at the new PNGs.

### On the Infinix phone (Android)

Android builds need the Android SDK and a JDK, which are **not installed yet** on this PC. Install Android Studio (or the command-line tools), run `flutter doctor --android-licenses`, turn on USB debugging on the phone, then `flutter run` or `flutter build apk --release`.

## What works

| Screen | Notes |
|---|---|
| Login | Email + password only. Demo buttons for a customer and a vendor account |
| Create account | Name, email, password + confirm, user type (Student, Faculty, Staff, Guard, Other) chosen once. Vendor accounts are not self-service |
| Home | Stall list, search, open / busy / closed by opening hours / not taking orders; "Your order" bar on every tab |
| Store menu | Categories, Available / Few left / Sold out (label + icon, not color only), add and quantity steppers, one stall per order |
| Order details | Cart, pickup-slot grid (full / few left / selected), subtotal + pickup-slot fee + total, empty state |
| Payment | Mock GCash / Maya, "DEMO" label, switch to simulate a failed payment, failed state |
| Order confirmed | Pickup code + QR |
| Orders / tracking | Live status timeline, cancel while "placed" (refund), show code sheet |
| Vendor dashboard | Orders by slot, "To cook" counts per dish, Start preparing → Mark ready → Confirm pickup by code, pause orders |
| Menu & stock | Sold-out toggle, seen by customers right away |

## Code map

```
lib/
  main.dart                  app + providers (+ ?demo= shortcut)
  core/theme/                AppColors, AppText, ThemeData  ← docs/design-system.md
  core/router/               go_router routes and role redirects
  core/format.dart           ₱ and time formatting
  domain/models.dart         entities                       ← docs/data-model.md
  domain/order_rules.dart    ALL ordering rules (slot capacity, sold out, cancel, status machine)
  data/repository.dart       QuickBiteRepository interface + DemoRepository (in memory)
  data/seed.dart             sample stalls / menu / slots (DEMO CONTENT)
  data/payment_gateway.dart  PaymentGateway interface + MockPaymentGateway
  state/session.dart         signed-in user + cart
  features/…                 screens (auth: login + sign-up, home, menu, order, payment, vendor)
  widgets/common.dart        shared widgets (badges, cards, stepper, notice)
```

To move to a real backend, write a `FirebaseRepository` or `SupabaseRepository` that implements `QuickBiteRepository`, and swap it in `main.dart`. The screens do not change.

## Placeholders the team must decide

- Pickup-slot fee: `kPickupSlotFee` = ₱2.00 in `domain/order_rules.dart` (example figure from the midterm pitch).
- Orders per slot: `kSlotCapacity` = 8 and slot length 10 min in `data/seed.dart`.
- Refund on cancel: the demo refunds the **full** amount (nothing is cooked yet while "placed").
- Unclaimed orders after the slot ends: **not implemented**, rule not decided.
- Accounts are in memory with plain-text demo passwords. A real build must use Firebase / Supabase Auth.
