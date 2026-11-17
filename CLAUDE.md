# CLAUDE.md — QuickBite Campus

Context for Claude Code when working in this repository.

## What this project is

QuickBite Campus is a campus food pre-ordering app for BatStateU Alangilan, made by the team PreBite Solutions for ENGG 405 – Technopreneurship. Users (students, faculty, staff, guards — not only students) browse a live menu, order ahead, pick a pickup time, and pay by phone. Vendors get an early view of orders.

Read `README.md` and everything in `docs/` before making product decisions.

## Current state

- Concept, survey validation, and a low-fidelity prototype exist. **No application code yet.**
- The tech stack is **not chosen yet**. Ask before scaffolding. Lance has worked with Flutter before, so Flutter (Android first, tested on an Infinix phone) is a reasonable default to propose, with Firebase or Supabase as a backend option.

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
| `design-system` | Setting or changing colors, fonts, spacing, components | Starter — tokens still to be chosen with the team |
| `hifi-design` | Turning a low-fidelity wireframe into a high-fidelity screen | Starter |
| `flutter-screen` | Building an app screen in code from a hi-fi design | Starter — depends on stack choice |
| `data-model` | Designing or changing the database (stores, menu, orders, slots) | Starter |
| `order-logic` | Pickup slots, order status, cancellation and refund rules | Starter |
| `payment-mock` | Payment screens and the GCash / Maya mock or sandbox | Starter |
| `survey-analysis` | Updating survey numbers from a new Google Form export | Starter |

Suggested order: `design-system` → `hifi-design` → (choose stack) → `data-model` → `order-logic` → `flutter-screen` → `payment-mock`.

Skills worth adding later: `usability-test` (plan and log user tests), `pitch-update` (keep the pitch deck in sync with the product), `vendor-onboarding` (setup guide for stall owners).
