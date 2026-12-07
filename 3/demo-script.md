# CruiseConnect: Checkpoint 3 Presentation and Demo Script

Slot: 10 minutes total. 1 min setup, 2 min presentation, 5 min demo, 2 min Q&A.
Both partners must speak. Anything in `[TBD]` still needs to be decided or filled in.

- Demo date and time: `[TBD]`
- Laptop used for the demo: `[TBD: Aksheen / Trinabh]`

---

## Before the slot (setup, 1 minute)

1. From the repository root, reset the database so every number below is correct:

   ```sh
   sh 3/build_app_db.sh
   ```

2. Open `3/Checkpoint3-slides.pptx` on slide 1.
3. Open a terminal at the repository root, with a large font, and type (don't press Enter yet):

   ```sh
   python3 2a/cruiseconnect.py
   ```

- [ ] `[TODO Trinabh]` Replace the ER diagram on slide 3 with the updated one (no `dv_current_size`, add `Activity_Closure`), then shorten the caption.
- [ ] `[TODO]` Rehearse once with a timer; the demo must fit in 5 minutes.

---

## Part 1: Presentation (2 minutes)

| Slide | Presenter | Time | What to say |
|---|---|---|---|
| 1. Title | `[TBD]` | ~20 s | Crew track cabins, excursions, dining and events in separate lists, so counts drift and ships get overbooked. CruiseConnect puts it all in one SQLite database that enforces the capacity rules. `[TBD: opening hook]` |
| 2. Who does what | `[TBD]` | ~20 s | Two users: passengers (browse, book, cancel, dine, itinerary) and staff (RSVPs, capacity, closing, cabins, events). Every booking includes a capacity check. |
| 3. Entities | `[TBD]` | ~25 s | 6 entities, 8 relationships, 3 many-to-many through junction tables, plus `Activity_Closure`. Dining uses 90-minute seatings; counts are kept by triggers. |
| 4. Tech stack | `[TBD]` | ~20 s | SQLite, Python menu app, and `db.py` as the only code that talks to the database (commit or rollback on every write). |
| 5. Parameterization | `[TBD]` | ~20 s | Every value is validated and bound as a `?` parameter, so input never becomes SQL. |
| 6. Complexity | `[TBD]` | ~15 s | Point at one example each: CTE + window, `UNION ALL`, the view, the triggers. "The demo shows them working." |

Hand-off line to the demo: `[TBD]`

---

## Part 2: Demo (5 minutes)

Press Enter on the `python3` command. Bold text is what to type.

### Passenger menu — presenter `[TBD]`, ~2.5 min

From the main menu choose the Passenger menu (option **2**).

| # | Type | Expected result | Say |
|---|---|---|---|
| P1 | **1**, port **nassau** | Only open Nassau excursions; the full Nassau Snorkeling (8/8) is not listed | Port match ignores case; full and closed excursions are hidden (view + join). |
| P2 | **2**, passenger **140**, excursion **2** | Finley Moreno booked on Cozumel Historic Town Walk; count 11 -> 12 | An INSERT; a trigger raises the count. |
| P3 | **3**, passenger **140**, excursion **2** | Booking removed; count 12 -> 11 | Our DELETE; a second trigger lowers the count. |
| P4 | **4**, passenger **141**, venue **6**, time **2027-03-02 19:00**, party **4** | Rejected: not enough seats at The Chef's Table (capacity 12) | Seats are computed from reservations overlapping the 90-minute window. |
| P5 | **4**, passenger **141**, venue **6**, time **2027-03-02 21:00**, party **4** | Reservation accepted | Later seating has room. |
| P6 | **5**, passenger **141** | Itinerary in time order, including the 21:00 dinner | Excursions, dining and events combined with `UNION ALL`. |

Optional, if time allows: Browse with port **`Nassau' OR '1'='1`** returns no rows (injection attempt is just a string).

Back to the main menu, then the Staff menu.

### Staff menu — presenter `[TBD]`, ~2.5 min

| # | Type | Expected result | Say |
|---|---|---|---|
| S1 | **2**, event **1**, passenger **150** | Parker Bianchi RSVPed to Broadway Revue; 27 -> 28 | Trigger raises the event count. |
| S2 | Repeat **2**, **1**, **150** | Rejected: already RSVPed | Duplicate is blocked. |
| S3 | **3** | Each venue's busiest 90-minute window | CTE + `ROW_NUMBER()`. |
| S4 | **5**, excursion **4**, capacity **3** | Rejected: below its 8 bookings | CHECK constraint. |
| S5 | **6**, passenger **2**, cabin id **1** | Rejected: cabin 301 is full | CHECK on cabin size. |
| S6 | **6**, passenger **2**, cabin id **60** | Blake Quintero moves from 404 to 1004; both counts update | Trigger updates old and new cabin. |
| S7 | **7**, type **1** (excursion), id **4** | Nassau Snorkeling closed | Insert into `Activity_Closure`; a trigger now refuses bookings on it. |

Note: these inputs were checked on a fresh database. `[TBD: rehearse once on the demo laptop]`

Note: RSVPs are made from the staff menu, while the use case diagram shows "RSVP to Event" under Passenger. If asked: `[TBD: answer, or update the diagram]`

Closing line: `[TBD]`

---

## Part 3: Q&A (2 minutes) — likely questions

| Question | Answer (who) |
|---|---|
| Why no stored count for dining? | Seats depend on the time window, so they are computed from overlapping 90-minute reservations. `[TBD who]` |
| How do you stop SQL injection? | `?` parameters everywhere; input never becomes SQL. `[TBD who]` |
| What happens if a write fails? | `db.py` rolls back and re-raises; the menu shows a message. `[TBD who]` |
| Why triggers instead of app code? | Counts stay right no matter who writes to the database. `[TBD who]` |
| Who did what? | `[TBD: one line each, matching Checkpoint3-contributions.pdf]` |
| `[TBD: other expected questions]` | |

---

## After the demo

- [ ] Reset the database again: `sh 3/build_app_db.sh`
- [ ] Fill in the demo row in `Checkpoint3-contributions.pdf` with who presented what.
