---
name: hifi-design
description: Turn a QuickBite Campus low-fidelity wireframe or screen description into a high-fidelity mockup using the design system. Use when asked for hi-fi screens, polished mockups, or prototype visuals.
---

# High-fidelity design

## Inputs

- The low-fi wireframe (image or PDF from "Assignment 3 - PreBite Solutions") or the screen list in `docs/product-requirements.md`.
- `docs/design-system.md` (run the `design-system` skill first if it is missing).

## Steps

1. List the screen's content from the wireframe: every element, its state, and its purpose. Keep the low-fi layout unless there is a usability reason to change it; note any change.
2. Build the mockup as a self-contained HTML file in `design/hifi/<screen-name>.html` at a 360×800 frame, using only design-system tokens.
3. Show realistic content: real stall names if the team gives them, Filipino canteen dishes (e.g. adobo, tortang talong, siomai rice), prices in ₱.
4. Include every state that matters: empty cart, sold-out item, slot full, payment failed, order ready.
5. Render a screenshot (headless browser) to `design/hifi/png/<screen-name>.png` and check it visually before reporting done.
6. Keep `design/hifi/index.html` as a gallery linking all screens in flow order.

## Screen order

Login → Home → Store Menu → Order Details → Payment → Order Confirmed → Order Tracking → Vendor Dashboard.

## Rules

- No placeholder lorem ipsum.
- Avoid generic "AI-looking" styling (emoji icons, heavy gradients, card shadows everywhere). Keep it clean and real.
- If Figma is used later, keep the HTML as the reference and note the Figma link here.
