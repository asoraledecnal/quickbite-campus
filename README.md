# QuickBite

**Order canteen food ahead. Pick it up on time.**

QuickBite is a food pre-ordering app for everyone at Batangas State University – Alangilan Campus: students, faculty, staff, and security guards. Users see a live menu, order before their break starts, pick a pickup time, and pay by phone. Vendors see orders early, so they cook the right amount.

Built by **PreBite Solutions** for ENGG 405 – Technopreneurship (IT-NT-4104).

---

## The problem

Breaks between classes are short, often 10–15 minutes inside 3–4 hour class blocks, and canteen lines eat most of that time.

- **Long lines:** 68% of surveyed users say long lines cut into their time to eat or rest.
- **Unknown menus:** 81% go to the canteen without knowing what is available.
- **Sold-out favorites:** popular dishes run out early ("Often tortang talong gets sold out quick." — survey respondent).
- **Vendor guesswork:** stalls can't see demand ahead of time, so food either runs out or goes to waste.

## The solution

| Feature | What it does |
|---|---|
| Live menu | Shows each stall's dishes with available / sold-out status. |
| Order ahead | Add food to an order before the break starts. |
| Pickup time | Choose a pickup slot so the food is ready on arrival. |
| Phone payment | Pay in the app (e.g. GCash / Maya). |
| Vendor view | Stalls see incoming orders and counts early to plan cooking. |

See [`docs/product-requirements.md`](docs/product-requirements.md) for user roles, screens, and MVP scope, and [`docs/user-flow.md`](docs/user-flow.md) for the ordering flow.

## Market validation

Customer survey (Google Form), 48 responses, 47 from Alangilan Campus:

| Finding | Result |
|---|---|
| Would use QuickBite | 70% yes (33), 28% maybe (13), 1 no |
| Go to the canteen without knowing what's available | 81% |
| Okay paying through their phone | 81% |
| Want to choose a pickup time | 74% |
| Long lines cut into time to eat or rest | 68% |

Details in [`docs/market-validation.md`](docs/market-validation.md). The paper vendor survey has not been digitized yet.

## How we earn

- **5% commission** on each order, paid by the stall.
- **₱2 pickup-slot fee** per order, paid by the customer, refunded if the order is cancelled before cooking starts.

Payments in the app are still a demo; QR Ph is planned. See [`docs/business-model.md`](docs/business-model.md) and the [Business Model Canvas](docs/business-model-canvas.md).

## Team — PreBite Solutions

| Role | Name |
|---|---|
| CEO | Lance Edward V. Dela Rosa |
| COO | Ronel Angelo P. Sales |
| CTO | Saara Jane Fermo |
| CMO | Ryu Alexander G. Macatangay |
| CFO | Ma. Fe A. Tenorio |
| CIO | Von Ian Chris M. Lozano |

## Project status

- [x] Venture idea chosen and validated with a customer survey
- [x] Low-fidelity prototype (Home, Store Menu, Order Details, Payment, Order Confirmed)
- [x] Preliminary and midterm pitches
- [ ] Digitize vendor survey results
- [x] Design system (BatStateU theme) and high-fidelity screens (`design/hifi/`)
- [x] Choose tech stack: Flutter, local demo data first
- [x] MVP prototype v0.1 (customer app + vendor view, mock payment) in `app/`
- [x] Real backend (Supabase) and Android build on the test phone
- [x] Stall sign-up and vendor menu tools (v0.3)
- [x] Pickup without typing a code, new name and app icon (v0.3.4)
- [x] Business Model Canvas and second demonstration
- [ ] Usability test with campus users and vendors

## Repository layout

```
.
├── README.md                     # This file
├── CLAUDE.md                     # Project context for Claude Code
├── .claude/skills/               # Claude Code skills (design-system, hifi-design, ...)
├── app/                          # Flutter app (see app/README.md)
├── design/hifi/                  # High-fidelity mockups (open index.html)
└── docs/
    ├── product-requirements.md   # Users, features, screens, MVP scope
    ├── user-flow.md              # Customer and vendor flows (Mermaid)
    ├── design-system.md          # Colors, type, components (BatStateU theme)
    ├── data-model.md             # Entities and access rules
    ├── qa/                       # Test plan, test cases, regression suite, bug reports, test runs
    ├── market-validation.md      # Survey results
    ├── business-model.md         # Revenue model
    └── team.md                   # Roles and responsibilities
```
