# CruiseConnect: Checkpoint 3 Presentation and Demo Script

Slot: 10 minutes total. 1 min setup, 2 min presentation, 5 min demo, 2 min Q&A.
Both partners must speak. 
--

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

### Passenger menu — presenter Aksheen, ~2.5 min

From the main menu choose the Passenger menu (option **2**).

**P1: Browse excursions.** Type **1**, port **nassau**, TALK, Type **2**, passenger **140**, excursion **4**, TALK
* Only excursions 5 and 6 are listed. Nassau also has a snorkeling tour (excursion 4), but it's full, so it's hidden. Booking it anyway shows: "Rejected: Nassau Snorkeling Reef Tour is full (8 of 8)."
* The port search ignores upper and lower case, and the list comes from our view, which hides full and closed excursions.

**P2: Book an excursion.** Type **1**, port **cozumel**, TALK, Type **2**, passenger **140**, excursion **2**, TALK
* Before booking, the Cozumel Historic Town Walk (excursion 2) shows 7 spots left, so 11 of 18 are taken. After booking, Finley Moreno is on it and the app prints "Excursion is now 12/18".
* This is an INSERT, and a trigger raises the count, not the Python code.

**P3: Cancel the booking.** Type **3**, passenger **140**, excursion **2**, TALK
* The booking is removed, and the count goes from 12 back to 11.
* This is our DELETE, and a second trigger lowers the count, so the numbers never drift.

**P4: Reserve dining, rejected.** Type **4**, passenger **141**, venue **6**, time **2027-03-02 19:00**, party **4**, TALK
* Rejected: The Chef's Table has 0 of its 12 seats free in that time slot.
* Free seats are calculated from reservations that overlap the 90-minute window, not from a stored count.

**P5: Reserve dining, accepted.** Type **4**, passenger **141**, venue **6**, time **2027-03-02 21:00**, party **4**, TALK
* Accepted: Sage Castillo gets a table for 4 at 21:00.
* The same check passes because the later time slot has room.

**P6: View itinerary.** Type **5**, passenger **141**, TALK
* Sage's excursions, dining and events appear in time order, including the new 21:00 dinner.
* One query combines all three tables with `UNION ALL`.

**Optional, if time allows: injection test.** Type **1**, port **`Nassau' OR '1'='1`**, TALK
* No rows are returned.
* The input is passed as a `?` parameter, so it's only ever treated as text, never as SQL.

Back to the main menu (**0**), then the Staff menu (**1**).

### Staff menu — presenter Trinabh, ~2.5 min

**S1: RSVP a passenger.** Type **2**, TALK, event **1**, passenger **150**, TALK
* Before choosing the event, the app lists every event's spots left: Broadway Revue (event 1) shows 13, so 27 of 40 are taken. After the RSVP, Parker Bianchi is going and the app prints "Event is now 28/40".
* This is an INSERT, and a trigger raises the event's count.

**S2: The same RSVP again.** Type **2**, event **1**, passenger **150**, TALK
* Rejected: Parker Bianchi already has an RSVP for the Broadway Revue.
* Duplicates are blocked, so nobody is counted twice.

**S3: Dining dashboard.** Type **3**, TALK
* It shows each venue's busiest 90-minute window.
* Uses a CTE (Common Table Expression: a named temporary query, `WITH … AS`) plus `ROW_NUMBER()` to rank each venue's times.

**S4: Update an excursion, rejected.** Type **5**, excursion **4**, **2** (capacity), TALK, **3**, TALK
* The prompt shows "currently 8, 8 booked", so the Nassau Snorkeling Reef Tour is full (8/8).
* Lowering the capacity to 3 is rejected and nothing is changed. A CHECK constraint in the database enforces this, even if the app's own check were skipped.

**S5: Move a passenger, accepted.** Type **6**, passenger **2**, cabin id **60**, TALK
* Blake Quintero moves from cabin 404 to cabin 1004, and the app prints both cabins' new occupants: 404 now has 2, and 1004 has 1.
* One trigger updates both cabins' counts: the old one goes down and the new one goes up.

**S6: Move a passenger, rejected.** Type **6**, passenger **2**, TALK, cabin id **1**, TALK
* The list of cabins with free beds doesn't include cabin 301 (id 1), because it's full. Moving Blake there anyway is rejected: "cabin 301 is full (3/3). Nothing was changed."
* The database refuses to let any cabin go over capacity.

**S7: Close a full activity.** Type **7**, type **1** (excursion), TALK, id **4**, TALK
* Before choosing, the app lists the full activities that are still open: Nassau Snorkeling Reef Tour at 8/8, so it's at maximum capacity. Then it's closed, and the browse view now lists it as CLOSED.
* A trigger now refuses any new booking for it, even if its capacity is raised later.

---

## Part 3: Q&A (2 minutes) — likely questions

| Question | Answer |
|---|---|
| Why no stored count for dining? | Seats depend on the time window, so they are computed from overlapping 90-minute reservations. |
| How do you stop SQL injection? | `?` parameters everywhere; input never becomes SQL. |
| What happens if a write fails? | `db.py` rolls back and re-raises; the menu shows a message. |
| Why triggers instead of app code? | Counts stay right no matter who writes to the database. |
