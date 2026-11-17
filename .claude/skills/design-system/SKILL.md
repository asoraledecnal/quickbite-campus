---
name: design-system
description: Define and apply the QuickBite Campus design system (colors, typography, spacing, components). Use before any high-fidelity design or UI code, and whenever brand or visual style changes.
---

# QuickBite Campus design system

The single source of truth is `docs/design-system.md`. Create it if it does not exist.

## Steps

1. Read `docs/design-system.md`. If it is missing, draft it and **ask the team to confirm** colors and fonts before using them. Do not invent final brand colors silently.
2. The file must define:
   - **Color tokens:** primary, primary-dark, surface, background, text, text-muted, success (available), danger (sold out), warning. Check text/background contrast is at least 4.5:1.
   - **Typography:** one font family for headings and body, size scale (e.g. 12/14/16/20/24/32), weights.
   - **Spacing scale:** 4-pt grid (4, 8, 12, 16, 24, 32).
   - **Radius and elevation.**
   - **Components:** button (primary/secondary/disabled), store card, menu item row (with available / sold-out state), cart summary, pickup-slot chip, status badge, bottom nav, input field.
3. When the stack is chosen, mirror the tokens in code (e.g. a Flutter `ThemeData` + `AppColors` class) and keep both in sync.

## Rules

- Mobile first: design at 360×800 (Android, Infinix test phone).
- Touch targets at least 48×48 dp.
- Sold-out must not rely on color alone: add a label or icon.
- Copy addresses everyone on campus, not only students.
