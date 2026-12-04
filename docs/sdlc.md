# Development process (SDLC)

How PreBite Solutions builds QuickBite Campus, and where the proof of each
step is in this repository. ENGG 405 Technopreneurship.

## Model: iterative (Agile-style)

We build the app in small versions. Each version goes through design,
build, test and release before the next one starts, and what we learn from
testing goes into the next version. This fits a startup: we can show a
working app early, then improve it from feedback instead of waiting for one
big final build.

```
Plan → Requirements → Design → Build → Test → Release → Feedback ─┐
                        ↑                                          │
                        └──────────── next version ────────────────┘
```

## Phases and evidence

| Phase | What we did | Proof in the repo |
|---|---|---|
| 1. Planning | Defined the problem (long canteen lines, short breaks, food waste) and the business model | `docs/business-model.md`, `docs/business-model-canvas.md` |
| 2. Requirements | Customer survey, user roles, user stories, screen list, MVP scope | `docs/market-validation.md`, `docs/product-requirements.md`, `docs/user-flow.md` |
| 3. Design | Design system, low-fi wireframes (Assignment 3), hi-fi mockups, data model, database schema | `docs/design-system.md`, `design/`, `docs/data-model.md`, `supabase/schema.sql` |
| 4. Development | Flutter app (Android), Supabase backend (database, login, photo storage, live updates) | `app/`, `supabase/` |
| 5. Testing | Automated tests, manual test cases, bug reports, code review, test on a real phone | `app/test/`, `docs/qa/` |
| 6. Deployment | Signed APK builds, GitHub Releases with install notes | GitHub Releases `v0.1.0`, `v0.3.0` |
| 7. Maintenance | Bug fixes found in testing, change log, version numbers | `CHANGELOG.md`, git history |

## Iterations so far

| Version | Date | Goal | Result |
|---|---|---|---|
| 0.1.0 | Nov 17, 2026 | First working prototype on demo data: customer order flow and vendor dashboard | 35 automated tests; 9 bugs found and fixed (BUG-001 to 009, one waits for the backend) |
| 0.2.0 | Dec 2, 2026 | Prepare the code for a real backend (test build only) | Same screens, Supabase-ready |
| 0.3.0 | Dec 2, 2026 | Live database, stall owner sign-up, vendor menu tools (add, edit, delete dishes, photos, hours), login with SR-Code or username | 54 automated tests; first live order placed from a phone (QB-2878) with live status updates |
| 0.3.1 | Dec 2, 2026 | Fix found in the live test: lists came out in reverse order | Fixed the same day |
| 0.3.2 | Dec 2, 2026 | Show the confirmed ₱2 pickup-slot fee before paying | Released with both APKs |
| 0.3.3 | Dec 4, 2026 | Owner feedback: typing the pickup code was a hassle. Vendor taps "Picked up" or customer taps "I got my food" | 55 automated tests pass |
| 0.3.4 | Dec 4, 2026 | App renamed to QuickBite with the new app icon | 55 automated tests pass; released with both APKs |

Each version is a git tag, and the 0.x.0 versions have a GitHub Release with
the APK, so any version shown in a demo can be installed again.

## How we test

| Level | What | How often |
|---|---|---|
| Unit | Order rules: slot capacity, sold out, daily limit, cancel, status order, pickup code; menu and login rules | Every change (`flutter test`) |
| Widget / end-to-end | Whole flows through the real screens: sign up, order, pay, track, vendor actions, add and delete dish | Every change |
| Screen sizes | Every screen on 8 phone sizes, large font and landscape, compared with saved screenshots | Every change |
| Code review | Review of each new version for bugs before release | Each version |
| Manual / device | Test cases in `docs/qa/test-cases.md` on a real Android phone | Each version |
| User acceptance | Real students, faculty, staff and vendors try the app | **Not done yet** (next step) |

## What is still missing

- **User acceptance testing (UAT)** with real campus users and at least one
  real stall owner. Only the team has used the app so far.
- **Real payments.** GCash and Maya are a demo; no money moves.
- **Admin screen.** New stalls are approved in the Supabase dashboard.
- **QR scanning** at pickup (the vendor types the code) and **Forgot password**.

## Next iteration (0.4, planned)

1. UAT with campus users and a stall owner, using the test cases and a short
   feedback form.
2. Fix what UAT finds.
3. Decide the payment path (GCash / Maya merchant API or manual confirmation).
