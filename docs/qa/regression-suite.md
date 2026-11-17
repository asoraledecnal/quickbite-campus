# Regression suite — QuickBite Campus

Run order: **automated → smoke → P0 → P1 → P2 → exploratory**. If smoke fails, stop and fix the build first.

## 0. Automated (every change, ~1 min)

```bash
cd app
flutter analyze        # must say "No issues found!"
flutter test           # must say "All tests passed!" (rules, flows, 8 phone models)
```

After an intended UI change, refresh the phone screenshots and look at them before committing:

```bash
flutter test test/devices --update-goldens
```

## 1. Smoke suite (before every demo or build share, ~10 min)

| # | Check | Test case |
|---|---|---|
| S1 | App opens to Login (no user-type chips); Create account works; Try the demo → Customer signs in | TC-AUTH-001, TC-AUTH-007 |
| S2 | Home shows 4 stalls, one closed | TC-HOME-001 |
| S3 | Sold-out dish has no add button | TC-MENU-001 |
| S4 | Add 1 adobo + 2 siomai; totals ₱175 + ₱2 = ₱177 | TC-ORD-003 |
| S5 | Proceed without slot is blocked; full slot can't be picked | TC-ORD-001, TC-ORD-002 |
| S6 | Mock payment succeeds; code + QR shown | TC-PAY-001, TC-CONF-001 |
| S7 | Profile → Sign out → Try the demo → Vendor (same tab); the new order appears under its slot; Start preparing → Mark ready works | TC-VEN-001, TC-VEN-002 |
| S8 | DEMO label visible on payment | TC-PAY-003 |

**Pass:** all 8. **Fail:** any one → no demo on this build.

## 2. Full regression (before a release or graded demo, ~60–75 min)

| Priority | Cases | Must pass |
|---|---|---|
| P0 (21) | TC-AUTH-001, 005, 007, 009 · TC-DEV-001 · TC-MENU-001 · TC-ORD-001, 002, 003, 005 · TC-PAY-001, 002 · TC-CONF-001 · TC-TRK-001, 002, 003 · TC-VEN-001, 002, 003, 004, 005 | 100% |
| P1 (13) | TC-AUTH-002, 003, 004, 006, 008 · TC-HOME-001 · TC-MENU-002, 003, 004 · TC-PAY-003 · TC-TRK-004 · TC-UI-001, 002 | ≥ 90% |
| P2 (4) | TC-HOME-002 · TC-MENU-005 · TC-ORD-004 · TC-PAY-004 | Track only |

**Release decision**

- **PASS:** all P0 pass, ≥ 90% P1 pass, no Critical bug open.
- **CONDITIONAL:** a P1 fails but has a workaround written in the test run report.
- **FAIL:** any P0 fails, or a payment / data-loss bug is open.

## 3. Targeted regression (after a change, ~15–30 min)

| If you changed… | Re-run |
|---|---|
| `domain/order_rules.dart` | All of section 0, TC-ORD-*, TC-TRK-002/003, TC-VEN-002/003/005 |
| `data/repository.dart` or seed data | Section 0, smoke, TC-VEN-* |
| Payment screen or gateway | TC-PAY-*, TC-CONF-001, TC-ORD-005 |
| Theme / colors / fonts | TC-UI-001, TC-UI-002, TC-DEV-001 (review the new phone screenshots) |
| Router / login / sign-up | TC-AUTH-*, smoke S1, S7, TC-DEV-001 |
| Fee or capacity constants | TC-ORD-002, TC-ORD-003, TC-TRK-002 |

## 4. Exploratory charters (30 min each)

1. **Lunch rush:** try to break slot capacity — many quick orders into one slot, cancel and re-order, switch stalls mid-order.
2. **Closing time:** order near and after a stall's closing time; pause and resume the stall during checkout.
3. **Odd input:** very long emails, emoji in search, spaces in pickup codes, rapid double taps on Pay.
4. **First-time user:** hand the phone to someone who has never seen the app; note where they hesitate on the pickup-slot step.
5. **Vendor on a busy day:** 10+ orders across slots — is the To-cook box still easy to read?
