# Design system — QuickBite Campus

> **Status:** v0.2 — **QuickBite orange** theme, matching the app icon (`quickbite-icon.svg`) and the pitch deck. The team chose orange over the BatStateU red on Nov 17, 2026. BatStateU gold stays as the "Ready" color.

Code mirror: `app/lib/core/theme/` (`app_colors.dart`, `app_theme.dart`). Hi-fi mockups: `design/hifi/tokens.css`. Keep all three in sync.

## Color tokens

| Token | Hex | Use |
|---|---|---|
| `brand` | `#EA580C` | Logo orange. Logo, illustrations, large shapes. **Not for white text** (3.56:1 fails) |
| `brand-light` | `#FB923C` | Start of the logo gradient (`brand-light` → `brand`) |
| `primary` | `#C2410C` | Buttons, links, active tab, Home header. Darker orange so white text passes |
| `primary-dark` | `#9A3412` | Pressed state, text on `primary-soft`, error text |
| `primary-soft` | `#FFF1E8` | Selected chip background, light highlights |
| `navy` | `#1E293B` | Logo clock badge, vendor dashboard header |
| `accent` | `#F5B800` | BatStateU gold. "Ready" badge and banner. Always dark text on it |
| `background` | `#F7F5F3` | Screen background (warm off-white) |
| `surface` | `#FFFFFF` | Cards, sheets, inputs |
| `border` | `#E6E1DE` | Dividers, card and input borders |
| `text` | `#1F1A1A` | Main text |
| `text-muted` | `#5E5654` | Secondary text, captions |
| `success` | `#1B7A43` | "Available", payment success |
| `success-soft` | `#E8F4EC` | Background of "Available" badge |
| `warning` | `#7A5300` on `#FFF4D6` | "Few left", "slot almost full" |
| `disabled` | `#4B4544` on `#ECE9E7` | Sold-out badge, disabled buttons |

### Contrast (WCAG AA needs 4.5:1)

| Pair | Ratio |
|---|---|
| white on `primary` | 5.18 |
| white on `primary-dark` | 7.31 |
| `primary` on `background` | 4.76 |
| `primary-dark` on `primary-soft` | 6.61 |
| white on `navy` | 14.63 |
| `text` on `background` | 15.82 |
| `text-muted` on `surface` | 7.15 |
| `success` on `success-soft` | 4.75 |
| `warning` text on its background | 6.25 |
| `text` on `accent` | 9.61 |
| `disabled` text on its background | 7.78 |
| white on `brand` (logo only) | 3.56 — do not use for text |

### Why sold-out is gray, not red or orange

Orange is the brand and button color. Sold-out uses the gray `disabled` badge **plus the words "Sold out"** and a dimmed photo, so it never relies on color alone.

## Typography

One family: **Poppins** (Google Fonts, free). Bundled in the app under `app/assets/fonts/`.

**Fallback: Noto Sans** (bundled). Poppins has no peso sign ₱ (U+20B1), so every text style lists Noto Sans as `fontFamilyFallback`. Check any new font for ₱ before switching (`fc-query --format='%{charset}' font.ttf`).

| Style | Size / line height | Weight | Use |
|---|---|---|---|
| `display` | 32 / 40 | 700 | Order code on the confirmation screen |
| `h1` | 24 / 32 | 700 | Screen titles |
| `h2` | 20 / 28 | 600 | Section titles, store name |
| `body-lg` | 16 / 24 | 500 | Item names, buttons |
| `body` | 14 / 20 | 400 | Normal text |
| `caption` | 12 / 16 | 500 | Badges, helper text |

## Spacing (4-pt grid)

`4, 8, 12, 16, 24, 32`. Screen side padding: 16. Gap between cards: 12.

## Radius and elevation

| Token | Value | Use |
|---|---|---|
| `radius-sm` | 8 | Badges, chips, thumbnails |
| `radius-md` | 12 | Cards, inputs, buttons |
| `radius-lg` | 20 | Bottom sheets, the QR card |
| `elevation-0` | border only (`border` color) | Default for cards. No shadows on lists |
| `elevation-1` | `0 2 8 rgba(31,26,26,.08)` | Bottom bar and sticky checkout bar only |

## Components

| Component | Spec |
|---|---|
| **Primary button** | 52 tall, full width, `primary` fill, white `body-lg` 600. Pressed: `primary-dark`. Disabled: `disabled` colors |
| **Secondary button** | 52 tall, `surface` fill, 1.5 border `primary`, `primary` text |
| **Store card** | 72×72 photo (`radius-sm`), name `body-lg` 600, location + "Open until 5:00 PM" `caption` muted, open/closed badge, chevron. Whole row is tappable |
| **Menu item row** | 64×64 photo, name, price `body` 600, status badge, round 40×40 add button (48×48 touch area). Sold out: photo 40% opacity, "Sold out" gray badge, add button hidden |
| **Quantity stepper** | − / count / +, each 36 visible inside 48 touch area, `border` outline |
| **Cart summary** | Subtotal, pickup-slot fee, total (h2). Sticky bottom bar with button |
| **Pickup-slot chip** | 44 tall, time range + "3 left". Selected: `primary-soft` fill + `primary` border. Full: gray, strike-through, "Full" |
| **Status badge** | `caption` text in a pill: Available (success), Few left (warning), Sold out (disabled), Ready (accent), Preparing (primary-soft) |
| **Bottom nav** | 3 tabs: Home, Orders, Profile. Active = `primary` icon + label |
| **Input field** | 52 tall, `surface`, 1 border `border`, focus border `primary` 2 |

## Rules

- **Phone only.** Design at 360×800 (Android, Infinix test phone). Must also work from 320×568 to 412×915, at 130% font size, and in landscape (orientation is not locked). On anything wider than 480 dp the app is a centered 480 dp column. Checked by `app/test/devices/`.
- Touch targets at least 48×48 dp.
- Copy addresses everyone on campus: "Order ahead, skip the line", not "for students".
- Icons: Material Symbols (outlined). No emoji in the UI.
- Payment screens must show a visible **"Demo — no real money"** label until real payments are added.

## Open for the team

- Add `quickbite-icon.svg` to the repo (e.g. `design/brand/`) and use it as the Android launcher icon.
