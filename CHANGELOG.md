# Changelog

What changed in each version of the QuickBite Campus app. The version is in
`app/pubspec.yaml` (`version: 0.3.0+3` = version name 0.3.0, build number 3)
and shows in Android under Settings > Apps > QuickBite Campus.

APK names: `QuickBite-Campus-v<version>-<backend>-arm64.apk`
- `supabase` = live database (needs `app/env.json`, not in git)
- `lunchtime-demo` = demo data, clock starts at 11:30 so the stalls are open

## 0.3.4 (Dec 4, 2026)

- The app is now called **QuickBite** (name under the icon and on the login
  screen).
- New app icon from the QuickBite logo (orange tile, bag with check, clock),
  with an adaptive icon for Android 8 and newer.

## 0.3.3 (Dec 4, 2026)

- Pickup without typing the code. The vendor taps **Picked up** and answers
  one pop-up, or the customer taps **I got my food** on the tracking screen
  once the order is ready. Either one finishes the order. The customer still
  shows the code so the vendor hands the food to the right person.
- Database: `supabase/migrations/004_pickup_without_code.sql` (new
  `mark_picked_up` function; run on the live project Dec 4).

## 0.3.2 (Dec 2, 2026)

- The ₱2 pickup-slot fee (now confirmed, with the 5% vendor commission) is
  explained above the pickup times, and the payment screen shows
  "Food ₱X + pickup-slot fee ₱2.00".

## 0.3.1 (Dec 2, 2026)

Found in the first live test on a phone (order QB-2878, live tracking OK).

- Stalls, dishes and orders came out in reverse order (Supabase sorts
  descending unless told otherwise). Now: open stalls first, then by name;
  dishes by category and name.

## 0.3.0 (Dec 2, 2026)

Live backend and vendor tools.

- Supabase backend: accounts, stalls, menus and orders in a real database,
  with the order rules checked again on the server and live updates.
- Stall owners register from the sign-up screen ("I run a stall"). A new
  stall stays hidden from customers until the QuickBite team approves it.
- Vendors add, edit and delete dishes, take or pick food photos, and change
  the stall name, picture and opening hours.
- Sign in with an email, SR-Code, username, or (vendors) the stall name.
- Done today list for vendors; the wrong-code message no longer shows the
  right pickup code.
- Fixes: Manila time on any phone time zone, no blank screen when offline,
  INTERNET permission for release builds.
- Database changes: `supabase/schema.sql` for a new project, or the files in
  `supabase/migrations/` (002, 003) for one that already ran the schema.

## 0.2.0 (Dec 2, 2026)

Test build only (APK, no separate commit; its code is part of 0.3.0).

- Code ready for Supabase; still demo data.

## 0.1.0 (Nov 17, 2026)

First prototype.

- Customer flow: sign-up with user type, stalls, menu with sold-out state,
  pickup slots, mock GCash / Maya payment, pickup code with QR, tracking,
  cancel.
- Vendor view: orders by slot, to-cook counts, mark ready, confirm pickup,
  sold-out switch, pause orders.
- Demo data in memory; 35 tests.
