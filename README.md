# CruiseConnect

CSE 111 Fall 2026 project by Aksheen Rathod and Trinabh Sharma.

CruiseConnect is a database application for the logistics of a cruise ship. Staff track
cabins, shore excursions, dining venues, and onboard events, and passengers book
excursions, reserve tables, and see their itinerary. Capacity limits are enforced by the
database itself, through CHECK constraints and triggers.

The application is a Python command-line program backed by SQLite3. Every database
operation sits behind a numbered menu, and every value the user types is passed to SQLite
as a `?` parameter, so user input can never change the meaning of a query.

## Requirements

- Python 3.8 or newer (standard library only, no packages to install)
- SQLite 3.25 or newer, for window functions (macOS ships with a recent enough `sqlite3`)

## Quick start

Run these from the repository root.

1. Build the application database:

   ```sh
   sh 3/build_app_db.sh
   ```

2. Start the application:

   ```sh
   python3 2a/cruiseconnect.py
   ```

   To open a different database file, pass its path:

   ```sh
   python3 2a/cruiseconnect.py path/to/database.sqlite3
   ```

The application writes to the database as you use it. Run `sh 3/build_app_db.sh` again
to reset it to the original sample data, for example before a demo.

## Using the application

The main menu offers a **Staff menu** and a **Passenger menu**. Every prompt can be
cancelled by pressing Enter, and invalid input is asked for again.

| Menu | Option | What it does | SQL |
|---|---|---|---|
| Staff | 1. Rosters | An event's RSVPs or an excursion's roster | SELECT with joins |
| Staff | 2. RSVP a passenger | Adds a passenger to an event | INSERT + trigger |
| Staff | 3. Dining dashboard | Each venue's busiest 90-minute window | CTE + `ROW_NUMBER()` |
| Staff | 4. Staff workload | What each staff member manages | LEFT JOIN + `COUNT` |
| Staff | 5. Update an excursion | Changes its cost or capacity | UPDATE |
| Staff | 6. Move a passenger | Moves a passenger to another cabin | UPDATE + trigger |
| Staff | 7. Close a full activity | Stops bookings for a full excursion or event | INSERT + trigger |
| Staff | 8. Update an event | Changes its time or location | UPDATE |
| Passenger | 1. Browse excursions | Excursions with spots left, optionally by port | SELECT from a view |
| Passenger | 2. Book an excursion | Books a spot if one is free | INSERT + trigger |
| Passenger | 3. Cancel a booking | Removes a booking | DELETE + trigger |
| Passenger | 4. Reserve dining | Books a table if enough seats are free | INSERT |
| Passenger | 5. View itinerary | Excursions, dining, and events in time order | `UNION ALL` |

Passengers are identified by passenger id (1 to 150 in the sample data).

## Database design

Six entities and eight relationships:

- **Entities:** Staff, Cabin, Passenger, Excursion, Dining_Venues, Event
- **One-to-many:** each passenger is assigned to one cabin, and each cabin, excursion,
  venue, and event is managed by one staff member
- **Many-to-many (junction tables):** Books_Excursion, Reserves_Dining, RSVPs_Event

Added in Checkpoint 3:

- **Activity_Closure** records excursions and events that staff have closed.
- **Triggers** keep the booking and RSVP counts on Excursion and Event correct as rows are
  added or removed, keep both cabins' counts correct when a passenger moves, and refuse
  bookings for closed activities.

Dining venues have no stored occupancy. Each reservation holds its seats for 90 minutes
from its start time, so free seats are calculated from overlapping reservations.

The ER diagram and use case diagram are in `3/er-diagram.png` and `3/use-case-diagram.png`. The design specification is `3/Checkpoint3-specs.pdf`.

## Repository layout

| Folder | Contents |
|---|---|
| `1a/` | Checkpoint 2 database: `schema.sql`, the sample data generator `gen_seed.py` and its output `seed.sql`, `build.sh`, the built `Checkpoint2-dbase.sqlite3`, and the data checks in `validate.sql` |
| `1b/` | Checkpoint 2 SQL script (`Checkpoint2-script.sql`, 36 statements) and its tests |
| `2a/` | The application: `cruiseconnect.py` (menus and SQL) and `db.py` (the `DatabaseManager` connection layer) |
| `3/` | Checkpoint 3: `Checkpoint3-script.sql` (changes since Checkpoint 2), `build_app_db.sh`, the application database `Checkpoint3-dbase.sqlite3`, tests, slides, contributions, and diagrams |

## Rebuilding and testing

| Command | What it does |
|---|---|
| `sh 1a/build.sh` | Regenerates the sample data and rebuilds `1a/Checkpoint2-dbase.sqlite3` |
| `sh 3/build_app_db.sh` | Rebuilds the application database from the Checkpoint 2 database and `Checkpoint3-script.sql` |
| `sh 1b/test.sh` | Runs the Checkpoint 2 script the way graders do and checks every statement |
| `sh 3/test.sh` | Runs the Checkpoint 3 script the way graders do and checks the new triggers |

The sample data uses a fixed random seed, so every rebuild produces the same database.
All names in it are made up.
