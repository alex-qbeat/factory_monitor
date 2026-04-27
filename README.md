# FactoryMonitor

iOS sample application, that digitalises the LEGO factory equipment/worker interaction to signal its state change with following signals:
🔴 stopped
🟡 winding up·down
🟢 producing
Workers signal state from a phone next to the machine; supervisors get a live fleet view, full history, and per-order correlation — all kept in sync in real time via Firebase Firestore.

> Take-home / proof of concept.

## Features

- **Role switch** — Worker / Supervisor in a segmented control. One binary, two roles.
- **Live equipment list** — `addSnapshotListener` on `equipment`. State changes propagate across devices in ~1s, no refresh.
- **Worker editing** — R / Y / G buttons inline on each row + a per-machine detail screen with larger controls.
- **Atomic state + history + order pin** — every state change runs a single Firestore *transaction* that updates `equipment.state` and appends a `history/{eventId}` doc with `serverTimestamp` *and* the equipment's current `orderId` (read inside the same txn). State, history and order attribution can never diverge.
- **Order queue (Bonus 1)** — workers see current / scheduled / recently completed orders for a machine. **Start** and **Complete** flip `order.status` and atomically set/clear `equipment.currentOrderId`.
- **History tab** — collection-group query over every machine's `history`. Each row shows the order chip pinned to that event.
- **Orders tab — correlation (Bonus 2)** — *live* list of all orders. Tap one for its full timeline + headline metrics: % time green / yellow / red and red-transition count.
- **Debug seed/wipe** — wrench menu next to the role picker (`#if DEBUG`) populates idempotent sample data with deterministic IDs.

## Roles & screens

| Role | Tab / screen | What it does |
| --- | --- | --- |
| Worker | Equipment list | Tap R/Y/G to change state. Tap a row → detail. |
| Worker | Equipment detail | Large state buttons + Current order + Scheduled queue (Start) + Recently completed. |
| Supervisor | Live | Live fleet view, read-only, with `Now: <orderId>` per row. |
| Supervisor | History | All state changes ever, newest first, with order chip per row. Pull-to-refresh. |
| Supervisor | Orders | Live list of orders → per-order timeline + state-distribution metrics. |

## Architecture

```text
              ┌──────────────────────────────┐
    Worker ──►│      FactoryMonitor app      │◄── Supervisor
              │      (SwiftUI / MVVM)        │
              └──────────────┬───────────────┘
                             │
                             │  • snapshot listeners (equipment, orders)
                             │  • transaction (state + history + orderId)
                             │  • batch (start/complete ↔ currentOrderId)
                             │  • collection-group reads (history)
                             ▼
              ┌──────────────────────────────┐
              │       Cloud Firestore        │
              │                              │
              │  equipment/{id}              │
              │  equipment/{id}/history/{id} │
              │  orders/{id}                 │
              └──────────────────────────────┘
```

### Data model

```text
equipment/{id}
├── name: String
├── state: "red" | "yellow" | "green"
├── currentOrderId: String?            // set by startOrder, cleared by completeOrder
└── history/{eventId}
    ├── state: "red" | "yellow" | "green"
    ├── timestamp: ServerTimestamp
    └── orderId: String?               // pinned at write time inside the transaction

orders/{id}
├── equipmentId, productCode, quantity
├── scheduledAt, startedAt?, completedAt?
└── status: "scheduled" | "in_progress" | "done"
```

Why these shapes:
- Current state on the equipment doc → live list is one cheap query.
- History as an append-only subcollection → fleet-wide reads via `collectionGroup("history")` don't change as you add machines.
- `orderId` denormalised at write time → state↔order correlation is one indexed query and is stable even if an order is later reassigned.
- Orders are top-level → reassigning to a different machine is one field update, supervisor cross-fleet queries stay simple.

## Project structure

```text
FactoryMonitor/
├── App/FactoryMonitorApp.swift          // @main + FirebaseApp.configure()
├── Core/                                // AppState (role), UserRole enum
├── Models/                              // Equipment, EquipmentEvent, Order
├── Services/
│   ├── EquipmentRepository.swift        // listen / fetch / transactional updateState
│   ├── OrderRepository.swift            // listen by equipment / listen all / start / complete
│   ├── HistoryRepository.swift          // all-history + per-order queries
│   └── DevSeedService.swift             // #if DEBUG: idempotent sample-data seed + wipe
├── ViewModels/                          // Equipment / OrderQueue / History / Orders
└── Views/                               // RootView, Worker/Supervisor, list/detail, history, orders
Resources/
├── Assets.xcassets
└── GoogleService-Info.plist
```

## Setup

1. **Clone** and open `FactoryMonitor.xcodeproj` in Xcode 15+.
2. **Firebase**: create a Firebase project, enable **Cloud Firestore**, drop your own `GoogleService-Info.plist` into `Resources/`. Bundle id is `oleksiikostiuchenko.FactoryMonitor` — change it in *Signing & Capabilities* if you create a new App ID.
3. **Run** on an iPhone simulator. SwiftPM resolves Firebase on first build. Deployment targets: iOS 17 / macOS 14 / visionOS 1. Signing team is intentionally blank so Xcode auto-picks yours.
4. **Seed** sample data: in the running app, tap the wrench (🛠️) next to the role picker → **Seed sample data**. Idempotent — safe to tap repeatedly. Manual seeding via the Firebase console is also possible (see [Schema reference](#schema-reference--manual-seeding)).
5. **Indexes**: the first time the **Worker → detail** or **Supervisor → Orders → \<order\>** screen is opened, Firestore prints a *Create index* link in the Xcode console — click it once. Two composite indexes are required: `orders(equipmentId, scheduledAt)` and the collection group `history(orderId)`.

## Demo — full walkthrough (recommended: 2 simulators)

The whole point of the architecture is reactive multi-device sync. To see it, run **two simulators side by side**:

```bash
# pick any two simulators you have, e.g.:
xcrun simctl list devices available | grep -E "iPhone (15|16)"

# run twice from Xcode: Product → Destination → ⟨pick A⟩ → ⌘R
# then change destination to ⟨B⟩ and ⌘R again — both apps stay running
```

Below, **A** = Worker (left simulator), **B** = Supervisor (right simulator). Every step shows the reactive effect on B as A acts.

### 0. First-time setup (do once, on either simulator)

1. Tap **🛠️ → Seed sample data**. Four equipment + four orders appear.

### 1. Live state propagation

1. **A**: Worker view, tap **Y** on the *Moulder 01* row.
2. **B**: switch to **Supervisor → Live**. The row's circle and label flip to yellow within ~1s. No refresh, no tap. ✅ live state.

### 2. Order start, current-order pin, history-with-order

1. **A**: tap the *Moulder 01* row → detail screen opens.
2. **A**: in the *Scheduled* section, tap **Start** on `O-1001` (LEGO 75300).
3. **B**: the Live row now shows **Now: O-1001** instead of **Idle**. ✅ `currentOrderId` synced.
4. **B**: switch to **Supervisor → Orders**. `O-1001`'s status badge has flipped from *Scheduled* → *In progress*. ✅ orders tab is live (snapshot listener).
5. **A**: tap **G** to set Moulder 01 green (producing). Tap **Y** then **R** then **G** a few times to simulate a real shift.
6. **B**: pull-to-refresh on **Supervisor → History**. Every row carries an **Order: LEGO 75300** chip on the events you just produced. ✅ `orderId` denormalised on history.

### 3. Per-order correlation (Bonus 2)

1. **B**: **Supervisor → Orders → tap `O-1001`**.
2. *State distribution* shows the % of time the machine spent green / yellow / red **while this order was active**, plus a count of red transitions.
3. *Timeline* lists every R/Y/G change, oldest to newest, that occurred during the order. ✅ correlation works.

### 4. Order completion

1. **A**: back in *Moulder 01* detail, tap **Complete order**.
2. **B → Live**: row reverts to **Idle**.
3. **B → Orders**: `O-1001` badge flips to *Done*. ✅ both UIs update from one Firestore mutation.

Subsequent state changes on Moulder 01 will be written with `orderId == nil` (the machine is between orders), and will appear in History without an order chip.

### 5. Idle behaviour & queue gating

1. **A**: open another machine's detail (e.g. *Printer 01*). Tap **Start** on `O-1003`. Confirm the **Start** button is now **disabled** on every other scheduled order for that machine — only one order at a time.
2. **A**: tap **Complete order**, then **Start** on a different scheduled order. Disabling lifts. ✅ queue gating.

### 6. Wipe (debug)

1. **A**: 🛠️ → **Wipe sample orders**.
2. **B → Live**: any "Now: …" lines on seeded equipment go back to **Idle**.
3. **B → Orders**: list empties of seeded orders.
4. **B → History**: untouched. Old chips that pointed to a now-deleted order fall back to showing the raw `orderId` (correct — history is an audit log, the wipe deliberately preserves it).
5. **A**: 🛠️ → **Seed sample data** again. Orders reappear with fresh `scheduledAt` timestamps. Existing equipment is preserved (idempotent seed).

### Single-simulator alternative

If you only have one simulator, all flows above work, you just lose the "watch B react to A" effect. Toggle the role picker to switch perspectives — the state in Firestore is the same.

## Trade-offs / what I'd do next

1. **Tests.** The repository protocols (`EquipmentRepository`, `OrderRepository`, `HistoryRepository`) exist precisely to make this easy — inject fakes into the view models. Cover state decoding, optimistic update, the per-order metrics calculation, and start/complete order transitions.
2. **Auth & device identity.** Replace the local role picker with Firebase Auth + per-device provisioning so every history entry is attributed to a worker, not just an order.
3. **Order management UI.** Orders today are seeded via the in-app debug menu or the Firebase console. A real supervisor screen would let users create / reschedule / cancel orders.
4. **UI states & error surfacing.** Loading / error toasts on every async path; repository failures are currently only logged.
5. **Codable models.** Adopt `@DocumentID` + `Codable` to remove the hand-rolled decoders.
6. **Push notifications.** "Equipment X went red" alerts for supervisors via FCM.
7. **CI.** Xcode Cloud / GitHub Actions to build + test on every PR.

## Schema reference / manual seeding

Use the in-app **🛠️ → Seed sample data** in Debug builds. If you must seed by hand, this is exactly what the seeder writes.

### `equipment/{id}` — required fields

- `name: String` — e.g. `"Moulder 01"`
- `state: String` — `"red"` | `"yellow"` | `"green"`
- `currentOrderId: String?` — leave the field out for idle machines.

### `orders/{id}` — required fields

- `equipmentId: String` — must match an `equipment` doc id.
- `productCode: String`, `quantity: Int`
- `scheduledAt: Timestamp` — pick *Set as current timestamp* in the console.
- `status: String` — start as `"scheduled"`. The app flips to `"in_progress"` and `"done"`.
- `startedAt: Timestamp?`, `completedAt: Timestamp?` — leave empty.

Sample IDs the seeder uses: equipment `M-01`, `M-02`, `P-01`, `A-01`; orders `O-1001`–`O-1004`.

## License

Take-home exercise — not licensed for production use.
