---
name: payment-mock
description: Build the QuickBite Campus payment step — a mock GCash / Maya flow for the prototype, and a path to a real sandbox later. Use for payment screens or payment code.
---

# Payment

## Phase 1: mock (for demos and class)

- Payment screen shows GCash and Maya options and the total.
- "Pay" simulates success or failure (toggle for demos) and creates a Payment record with status.
- Clearly label it as a demo. No real money, no real credentials.

## Phase 2: real (only after team decision)

- Research the current GCash / Maya merchant or payment-gateway options (e.g. PayMongo, Xendit) and their fees.
- Use sandbox keys only. Keys go in `.env`, never in the repo.

## Rules

- Never log or store card numbers or wallet PINs.
- Payment fees affect `docs/business-model.md`; update it when known.
