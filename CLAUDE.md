# CLAUDE.md — QuickBite Campus

Context for Claude Code when working in this repository.

## What this project is

QuickBite Campus is a campus food pre-ordering app for BatStateU Alangilan, made by the team PreBite Solutions for ENGG 405 – Technopreneurship. Users (students, faculty, staff, guards — not only students) browse a live menu, order ahead, pick a pickup time, and pay by phone. Vendors get an early view of orders.

Read `README.md` and everything in `docs/` before making product decisions.

## Current state

- Concept, survey validation, low-fidelity prototype, **design system** (`docs/design-system.md`, QuickBite orange to match the logo and pitch; BatStateU gold for "Ready") and **hi-fi mockups** (`design/hifi/index.html`) exist.
- **Stack chosen (Nov 17, 2026): Flutter 3.50**, Android first, Chrome for quick demos. SDK at `~/development/flutter` (add `~/development/flutter/bin` to PATH). Android SDK not installed yet.
- **Backend: local demo data** behind `QuickBiteRepository` (`app/lib/data/`). Firebase or Supabase later.
- App prototype v0.1 in `app/` covers all 8 MVP screens. See `app/README.md`.
- Flutter 3.50 note: import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart` (deprecated since 3.47).

## Rules

- Do not invent survey numbers, vendor data, or prices. The business model figures (commission %, pickup-slot fee) are placeholders until the team agrees on them.
- The vendor survey was done on paper and is not digitized. Don't cite vendor results.
- The VoltHub "Adaptive Charger" deck in the course materials is a sample from the professor, not this project.
- Users are everyone on campus. Don't write copy that says "students" only.
- Lance prefers getting code as whole files (or a .zip), not partial snippets to paste.

## MVP scope (from docs/product-requirements.md)

1. Store list (Home)
2. Store menu with available / sold-out status
3. Cart and order details with pickup-slot selection
4. Phone payment (GCash / Maya) — can be mocked for the prototype
5. Order confirmation with an order code / QR for pickup
6. Vendor view: incoming orders, counts per dish, mark ready, toggle sold-out

## Skills for this project

Starter skills live in `.claude/skills/`. Claude Code loads them automatically. Each one is a first draft: improve it as the project grows, and add new ones when a task repeats.

| Skill | Use it when | Status |
|---|---|---|
| `design-system` | Setting or changing colors, fonts, spacing, components | v0.2 QuickBite orange (team decision, Nov 17 2026) |
| `hifi-design` | Turning a low-fidelity wireframe into a high-fidelity screen | Starter |
| `flutter-screen` | Building an app screen in code from a hi-fi design | Flutter chosen |
| `data-model` | Designing or changing the database (stores, menu, orders, slots) | Starter |
| `order-logic` | Pickup slots, order status, cancellation and refund rules | Starter |
| `payment-mock` | Payment screens and the GCash / Maya mock or sandbox | Starter |
| `survey-analysis` | Updating survey numbers from a new Google Form export | Starter |
| `flutter-build-responsive-layout` | Layouts that must work on every phone size (official Flutter skill; don't lock orientation) | Installed from flutter/agent-plugins (BSD-3), see its SOURCE.md |
| `flutter-add-integration-test` | Tests that tap through the real app on a phone (`integration_test/`). Put the driver hook in a test entry file, never in `lib/main.dart` | Installed from flutter/agent-plugins (BSD-3) |
| `flutter-fix-layout-issues` | "RenderFlex overflowed", unbounded height/width errors | Installed from flutter/agent-plugins (BSD-3) |
| `flutter-apply-architecture-best-practices` | Adding the backend or a big feature. Guidance only: keep the current `features/`, `data/`, `domain/` layout unless the team decides to restructure | Installed from flutter/agent-plugins (BSD-3) |
| `ui-ux-pro-max` | UX rule checks (`--domain ux`), Flutter UI guidance (`--stack flutter`), pre-delivery checklist. **Never** let it replace `docs/design-system.md` colors/fonts | Installed from nextlevelbuilder (MIT), see its SOURCE.md |
| `qa-test-planner` | Test plans, manual test cases, regression suites, bug reports (call it by name: `/qa-test-planner`) | Installed from softaworks/agent-toolkit (MIT), see its SOURCE.md |

Suggested order: `design-system` → `hifi-design` → (choose stack) → `data-model` → `order-logic` → `flutter-screen` → `payment-mock`.

Skills worth adding later: `usability-test` (plan and log user tests), `pitch-update` (keep the pitch deck in sync with the product), `vendor-onboarding` (setup guide for stall owners).
