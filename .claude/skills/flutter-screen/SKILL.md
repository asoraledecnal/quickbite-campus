---
name: flutter-screen
description: Build a QuickBite Campus app screen in Flutter from its high-fidelity design. Use when implementing or changing UI code. Confirm the stack is Flutter first.
---

# Flutter screen

## Before starting

- Confirm the team chose Flutter. If not, adapt this skill to the chosen stack.
- Read the screen's hi-fi file in `design/hifi/` and `docs/design-system.md`.

## Project layout (proposed)

```
app/lib/
  core/theme/      # AppColors, AppTextStyles, ThemeData from design tokens
  core/router/     # go_router routes
  features/<feature>/
    data/          # repositories, DTOs
    domain/        # models
    presentation/  # screens, widgets, state
```

## Steps

1. Create the screen under `features/<feature>/presentation/`.
2. Use theme tokens only. No hard-coded colors or font sizes.
3. Split reusable parts into widgets (store card, menu item row, slot chip).
4. Handle loading, empty, and error states.
5. Add a widget test for the main state.
6. Run `flutter analyze` and `flutter test`. Fix all issues before reporting done.

## Rules

- Deliver whole files, never partial snippets.
- Test on Android first (Infinix X6882).
