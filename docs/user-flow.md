# User flows

## Customer ordering flow

```mermaid
flowchart LR
    A[Login] --> B[Home: choose store]
    B --> C[Store Menu]
    C -->|add items| D[Order Details]
    D -->|pick pickup slot| E[Payment]
    E --> F[Order Confirmed: code / QR]
    F --> G[Order Tracking]
    G -->|status: ready| H[Pick up at stall]
```

## Vendor flow

```mermaid
flowchart LR
    V1[Vendor login] --> V2[Dashboard: orders by pickup slot]
    V2 --> V3[See dish counts and cook]
    V2 --> V4[Toggle sold-out items]
    V3 --> V5[Mark order ready]
    V5 --> V6[Tap Picked up, or the customer taps I got my food]
```

## Order status

```mermaid
stateDiagram-v2
    [*] --> Placed
    Placed --> Preparing: vendor accepts
    Placed --> Cancelled: customer cancels
    Preparing --> Ready
    Ready --> PickedUp: code confirmed
    PickedUp --> [*]
    Cancelled --> [*]
```
