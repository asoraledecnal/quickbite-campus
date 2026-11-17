# Data model

> **Status:** v0.1. The first build uses **local demo data** (in memory, reset on restart) behind a repository interface. The same entities map to Firebase or Supabase later. Code: `app/lib/domain/models.dart`, `app/lib/data/`.

## Entities

```mermaid
erDiagram
    USER ||--o{ ORDER : places
    USER ||--o| STORE : "owns (vendor)"
    STORE ||--o{ MENU_ITEM : sells
    STORE ||--o{ PICKUP_SLOT : offers
    STORE ||--o{ ORDER : receives
    PICKUP_SLOT ||--o{ ORDER : "is booked by"
    ORDER ||--|{ ORDER_ITEM : contains
    MENU_ITEM ||--o{ ORDER_ITEM : "is ordered as"
    ORDER ||--o| PAYMENT : "is paid by"
```

### User

| Field | Type | Notes |
|---|---|---|
| id | string | |
| name | string | |
| email | string | University email |
| role | enum | `student`, `faculty`, `staff`, `guard`, `other`, `vendor`, `admin` |
| storeId | string? | Only for vendors |

### Store

| Field | Type | Notes |
|---|---|---|
| id | string | |
| name | string | |
| location | string | e.g. "Main canteen" |
| opensAt / closesAt | time | |
| isOpen | bool | Vendor can pause orders |

### MenuItem

| Field | Type | Notes |
|---|---|---|
| id | string | |
| storeId | string | |
| name | string | |
| category | string | Rice meals, Sides, Drinks |
| price | int | Centavos, to avoid float errors (₱75.00 = 7500) |
| isAvailable | bool | Vendor's sold-out toggle |
| dailyLimit | int? | Optional |
| soldToday | int | Used for "Few left" when `dailyLimit` is set |

### PickupSlot

| Field | Type | Notes |
|---|---|---|
| id | string | |
| storeId | string | |
| start / end | datetime | 10-minute slots in the demo |
| capacity | int | Orders per slot (team still to decide; demo uses 8) |
| bookedCount | int | |

### Order

| Field | Type | Notes |
|---|---|---|
| id | string | |
| code | string | Pickup code, e.g. `QB-4821`. Also encoded in the QR |
| customerId | string | |
| storeId | string | |
| slotId | string | |
| items | OrderItem[] | menuItemId, name, unitPrice, quantity (name and price copied at order time) |
| subtotal / slotFee / total | int | Centavos |
| status | enum | `placed`, `preparing`, `ready`, `pickedUp`, `cancelled` |
| createdAt | datetime | |

### Payment

| Field | Type | Notes |
|---|---|---|
| id | string | |
| orderId | string | |
| method | enum | `gcash`, `maya`, `cash` |
| amount | int | Centavos |
| status | enum | `pending`, `succeeded`, `failed`, `refunded` |
| reference | string | Mock reference in the demo. **Never** store PINs or card numbers |

## Access rules (for the real backend)

- Customers can read and create only their own orders.
- Vendors can read and update only orders where `storeId` is their store, and edit only their store's menu items and slots.
- Only the backend (or a Cloud Function / Postgres function) changes `bookedCount` and `Payment.status`, so a client cannot book past capacity or mark itself paid.

## Seed data

`app/lib/data/seed.dart` has 4 sample stalls with sample dishes and prices. These are **demo content, not real vendor data**. Replace them when real stalls sign up.
