"""
CruiseConnect: interactive command-line application (Checkpoint 3).

All SQL lives in this file and runs through DatabaseManager (db.py). Every value
typed by the user is passed as a "?" parameter, never pasted into the SQL text,
so user input cannot change the meaning of a query (no SQL injection).

Usage:  python3 cruiseconnect.py [path/to/database.sqlite3]
The default database is ../3/Checkpoint3-dbase.sqlite3 (see 3/build_app_db.sh).
"""
import os
import sqlite3 as sq
import sys
from datetime import datetime
from decimal import Decimal, InvalidOperation

from db import DatabaseManager

DEFAULT_DB = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                          "..", "3", "Checkpoint3-dbase.sqlite3")


# --------------------------------------------------------------------------
# Input and output helpers
# --------------------------------------------------------------------------
def ask_int(prompt, minimum=1):
    """
    Asks for a whole number >= minimum, repeating until the input is valid.

    Returns:
        the integer, or None if the user just presses Enter (cancel)
    """
    while True:
        text = input(f"{prompt} (Enter to cancel): ").strip()
        if text == "":
            return None
        try:
            value = int(text)
        except ValueError:
            print("  Please enter a whole number.")
            continue
        if value < minimum:
            print(f"  The number must be at least {minimum}.")
            continue
        return value


def ask_money(prompt):
    """Asks for a non-negative dollar amount with at most 2 decimals; None = cancel."""
    while True:
        text = input(f"{prompt} (Enter to cancel): ").strip().lstrip("$")
        if text == "":
            return None
        try:
            value = Decimal(text)
        except InvalidOperation:
            print("  Please enter an amount such as 125.99.")
            continue
        if not value.is_finite() or value < 0 or value != value.quantize(Decimal("0.01")):
            print("  The amount must be 0 or more with at most 2 decimal places.")
            continue
        return float(value)


def ask_text(prompt, max_len=100):
    """Asks for non-empty text up to max_len characters; None = cancel."""
    while True:
        text = input(f"{prompt} (Enter to cancel): ").strip()
        if text == "":
            return None
        if len(text) > max_len:
            print(f"  Please keep it under {max_len} characters.")
            continue
        return text


def ask_datetime(prompt):
    """
    Asks for a date and time as YYYY-MM-DD HH:MM and returns it in the database
    format 'YYYY-MM-DD HH:MM:SS'; None = cancel.
    """
    while True:
        text = input(f"{prompt} as YYYY-MM-DD HH:MM (Enter to cancel): ").strip()
        if text == "":
            return None
        try:
            return datetime.strptime(text, "%Y-%m-%d %H:%M").strftime("%Y-%m-%d %H:%M:%S")
        except ValueError:
            print("  That is not a valid date and time, e.g. 2027-03-03 17:00.")


def ask_choice(title, options):
    """
    Prints a numbered menu and returns the chosen number (0 = back/exit).

    Args:
        title: heading text
        options: list of option labels, numbered from 1
    """
    print(f"\n=== {title} ===")
    for i, label in enumerate(options, 1):
        print(f"  {i}. {label}")
    print("  0. Back" if title != "CruiseConnect" else "  0. Exit")
    while True:
        text = input("Choose an option: ").strip()
        if text.isdigit() and 0 <= int(text) <= len(options):
            return int(text)
        print(f"  Please enter a number from 0 to {len(options)}.")


def print_table(rows):
    """Prints sqlite3 rows as an aligned table with a header; handles empty results."""
    if not rows:
        print("  (no rows)")
        return
    headers = rows[0].keys()
    cells = [["" if v is None else str(v) for v in r] for r in rows]
    widths = [max(len(h), *(len(c[i]) for c in cells)) for i, h in enumerate(headers)]
    line = "  ".join("-" * w for w in widths)
    print("  ".join(h.ljust(w) for h, w in zip(headers, widths)))
    print(line)
    for c in cells:
        print("  ".join(v.ljust(w) for v, w in zip(c, widths)))
    print(f"({len(rows)} row{'s' if len(rows) != 1 else ''})")


def show(db, sql, params=()):
    """Runs a SELECT and prints the result table."""
    print()
    print_table(db.read(sql, params))


# --------------------------------------------------------------------------
# Staff menu actions
# --------------------------------------------------------------------------
def list_roster(db):
    """Staff 1: show an event's RSVPs or an excursion's roster (join queries)."""
    kind = ask_choice("Which list?", ["Event RSVPs", "Excursion roster"])
    if kind == 0:
        return
    if kind == 1:
        show(db, "SELECT ev_event_id AS id, ev_name, ev_event_time, "
                 "ev_current_size || '/' || ev_capacity AS filled FROM Event ORDER BY ev_event_id")
        event_id = ask_int("Event id")
        if event_id is None:
            return
        event = db.read("SELECT ev_name FROM Event WHERE ev_event_id = ?", (event_id,))
        if not event:
            print(f"  No event with id {event_id}.")
            return
        print(f"\nRSVPs for {event[0]['ev_name']}")
        show(db, "SELECT P.p_passenger_id AS id, P.p_name, P.p_email, C.c_cabin_number AS cabin, R.rsvp_date "
                 "FROM RSVPs_Event R "
                 "JOIN Passenger P ON R.p_passenger_id = P.p_passenger_id "
                 "JOIN Cabin C ON P.p_cabin_id = C.c_cabin_id "
                 "WHERE R.ev_event_id = ? ORDER BY P.p_name", (event_id,))
    else:
        show(db, "SELECT ex_excursion_id AS id, ex_port_name, ex_description, ex_excursion_date, "
                 "ex_current_size || '/' || ex_capacity AS filled FROM Excursion ORDER BY ex_excursion_id")
        ex_id = ask_int("Excursion id")
        if ex_id is None:
            return
        ex = db.read("SELECT ex_description FROM Excursion WHERE ex_excursion_id = ?", (ex_id,))
        if not ex:
            print(f"  No excursion with id {ex_id}.")
            return
        print(f"\nRoster for {ex[0]['ex_description']}")
        show(db, "SELECT P.p_passenger_id AS id, P.p_name, P.p_phone, B.booking_date "
                 "FROM Books_Excursion B "
                 "JOIN Passenger P ON B.p_passenger_id = P.p_passenger_id "
                 "WHERE B.ex_excursion_id = ? ORDER BY P.p_name", (ex_id,))


def rsvp_passenger(db):
    """Staff 2: RSVP a passenger to an event; trg_AfterEventRSVP raises the event count."""
    show(db, "SELECT ev_event_id AS id, ev_name, ev_event_time, "
             "ev_capacity - ev_current_size AS spots_left FROM Event ORDER BY ev_event_id")
    event_id = ask_int("Event id")
    if event_id is None:
        return
    passenger_id = ask_int("Passenger id")
    if passenger_id is None:
        return

    event = db.read("SELECT ev_name, ev_capacity, ev_current_size FROM Event WHERE ev_event_id = ?", (event_id,))
    person = db.read("SELECT p_name FROM Passenger WHERE p_passenger_id = ?", (passenger_id,))
    if not event:
        print(f"  Rejected: no event with id {event_id}.")
        return
    if not person:
        print(f"  Rejected: no passenger with id {passenger_id}.")
        return
    if event[0]["ev_current_size"] >= event[0]["ev_capacity"]:
        print(f"  Rejected: {event[0]['ev_name']} is full ({event[0]['ev_capacity']} of {event[0]['ev_capacity']}).")
        return
    if db.read("SELECT 1 FROM Activity_Closure WHERE ac_type = 'EVENT' AND ac_activity_id = ?", (event_id,)):
        print(f"  Rejected: {event[0]['ev_name']} has been closed.")
        return
    try:
        changed = db.write(
            "INSERT INTO RSVPs_Event (p_passenger_id, ev_event_id) "
            "SELECT ?, E.ev_event_id FROM Event E WHERE E.ev_event_id = ? "
            "AND NOT EXISTS (SELECT 1 FROM RSVPs_Event R "
            "WHERE R.p_passenger_id = ? AND R.ev_event_id = E.ev_event_id)",
            (passenger_id, event_id, passenger_id))
    except sq.Error as e:
        print(f"  Rejected by the database: {e}")
        return
    if changed == 0:
        print(f"  {person[0]['p_name']} already has an RSVP for {event[0]['ev_name']}.")
        return
    now = db.read("SELECT ev_current_size, ev_capacity FROM Event WHERE ev_event_id = ?", (event_id,))[0]
    print(f"  Done: {person[0]['p_name']} is going to {event[0]['ev_name']}. "
          f"Event is now {now['ev_current_size']}/{now['ev_capacity']} (updated by trigger).")


def dining_dashboard(db):
    """Staff 3: each venue's busiest time (statement 35: CTE + ROW_NUMBER window)."""
    show(db, """
        WITH SlotOccupancy AS (
            SELECT S.dv_venue_id, S.reservation_time, SUM(R.party_size) AS people_seated
            FROM (SELECT DISTINCT dv_venue_id, reservation_time FROM Reserves_Dining) S
            JOIN Reserves_Dining R
              ON R.dv_venue_id = S.dv_venue_id
             AND R.reservation_time <= S.reservation_time
             AND datetime(R.reservation_time, '+90 minutes') > S.reservation_time
            GROUP BY S.dv_venue_id, S.reservation_time
        ),
        RankedSlots AS (
            SELECT dv_venue_id, reservation_time, people_seated,
                   ROW_NUMBER() OVER (PARTITION BY dv_venue_id
                                      ORDER BY people_seated DESC, reservation_time) AS slot_rank
            FROM SlotOccupancy
        )
        SELECT V.dv_name AS venue, V.dv_capacity AS capacity,
               RS.reservation_time AS busiest_time, RS.people_seated
        FROM RankedSlots RS
        JOIN Dining_Venues V ON RS.dv_venue_id = V.dv_venue_id
        WHERE RS.slot_rank = 1
        ORDER BY V.dv_venue_id""")


def staff_workload(db):
    """Staff 4: workload per staff member (statement 16: LEFT JOINs + COUNT DISTINCT)."""
    show(db, """
        SELECT S.s_name AS name, S.s_role AS role,
               COUNT(DISTINCT C.c_cabin_id) AS cabins,
               COUNT(DISTINCT X.ex_excursion_id) AS excursions,
               COUNT(DISTINCT V.dv_venue_id) AS venues,
               COUNT(DISTINCT E.ev_event_id) AS events
        FROM Staff S
        LEFT JOIN Cabin C ON S.s_staff_id = C.c_staff_id
        LEFT JOIN Excursion X ON S.s_staff_id = X.ex_staff_id
        LEFT JOIN Dining_Venues V ON S.s_staff_id = V.dv_staff_id
        LEFT JOIN Event E ON S.s_staff_id = E.ev_staff_id
        GROUP BY S.s_staff_id, S.s_name, S.s_role
        ORDER BY S.s_staff_id""")


def update_excursion(db):
    """Staff 5: change an excursion's cost or capacity; CHECK constraints reject bad values."""
    show(db, "SELECT ex_excursion_id AS id, ex_port_name, ex_description, ex_cost, "
             "ex_current_size AS booked, ex_capacity FROM Excursion ORDER BY ex_excursion_id")
    ex_id = ask_int("Excursion id")
    if ex_id is None:
        return
    ex = db.read("SELECT ex_description, ex_cost, ex_capacity, ex_current_size "
                 "FROM Excursion WHERE ex_excursion_id = ?", (ex_id,))
    if not ex:
        print(f"  No excursion with id {ex_id}.")
        return
    ex = ex[0]
    field = ask_choice("Update which field?", ["Cost", "Capacity"])
    if field == 0:
        return
    if field == 1:
        value = ask_money(f"New cost (currently ${ex['ex_cost']:.2f})")
        sql = "UPDATE Excursion SET ex_cost = ? WHERE ex_excursion_id = ?"
        what = f"cost to ${value:.2f}" if value is not None else ""
    else:
        value = ask_int(f"New capacity (currently {ex['ex_capacity']}, {ex['ex_current_size']} booked)")
        sql = "UPDATE Excursion SET ex_capacity = ? WHERE ex_excursion_id = ?"
        what = f"capacity to {value}"
    if value is None:
        return
    try:
        db.write(sql, (value, ex_id))
    except sq.IntegrityError:
        if field == 2 and value < ex["ex_current_size"]:
            print(f"  Rejected: capacity {value} is below the {ex['ex_current_size']} passengers "
                  f"already booked on '{ex['ex_description']}'. Nothing was changed.")
        else:
            print("  Rejected: the database refused that value. Nothing was changed.")
        return
    print(f"  Done: set '{ex['ex_description']}' {what}.")


def move_passenger(db):
    """Staff 6: move a passenger to another cabin; trg_PassengerCabinMove fixes both counts."""
    passenger_id = ask_int("Passenger id")
    if passenger_id is None:
        return
    person = db.read("SELECT P.p_name, P.p_cabin_id, C.c_cabin_number FROM Passenger P "
                     "JOIN Cabin C ON P.p_cabin_id = C.c_cabin_id WHERE P.p_passenger_id = ?", (passenger_id,))
    if not person:
        print(f"  No passenger with id {passenger_id}.")
        return
    p = person[0]
    print(f"  {p['p_name']} is in cabin {p['c_cabin_number']}. Cabins with room:")
    show(db, "SELECT c_cabin_id AS id, c_cabin_number AS cabin, c_deck AS deck, "
             "c_capacity - c_current_size AS free_beds FROM Cabin "
             "WHERE c_current_size < c_capacity ORDER BY c_deck, c_cabin_number")
    cabin_id = ask_int("Destination cabin id")
    if cabin_id is None:
        return
    if cabin_id == p["p_cabin_id"]:
        print("  That is already their cabin. Nothing was changed.")
        return
    cabin = db.read("SELECT c_cabin_number, c_current_size, c_capacity FROM Cabin WHERE c_cabin_id = ?", (cabin_id,))
    if not cabin:
        print(f"  Rejected: no cabin with id {cabin_id}.")
        return
    try:
        db.write("UPDATE Passenger SET p_cabin_id = ? WHERE p_passenger_id = ?", (cabin_id, passenger_id))
    except sq.IntegrityError:
        print(f"  Rejected: cabin {cabin[0]['c_cabin_number']} is full "
              f"({cabin[0]['c_current_size']}/{cabin[0]['c_capacity']}). Nothing was changed.")
        return
    print(f"  Done: {p['p_name']} moved from cabin {p['c_cabin_number']} to {cabin[0]['c_cabin_number']}.")
    show(db, "SELECT c_cabin_number AS cabin, c_current_size AS occupants, c_capacity "
             "FROM Cabin WHERE c_cabin_id IN (?, ?)", (p["p_cabin_id"], cabin_id))


def close_full_activity(db):
    """
    Staff 7: close a full excursion or event so it takes no more bookings/RSVPs.
    Only full activities can be closed. The guarded INSERT repeats that check in SQL.
    """
    kind = ask_choice("Close which kind?", ["Excursion", "Event"])
    if kind == 0:
        return
    if kind == 1:
        label, table_sql, id_col, name_col, cur_col, cap_col = (
            "EXCURSION", "Excursion", "ex_excursion_id", "ex_description", "ex_current_size", "ex_capacity")
    else:
        label, table_sql, id_col, name_col, cur_col, cap_col = (
            "EVENT", "Event", "ev_event_id", "ev_name", "ev_current_size", "ev_capacity")
    # column names above are fixed constants chosen by the program, never user text
    print("\nFull activities that are still open:")
    full = db.read(f"SELECT {id_col} AS id, {name_col} AS name, {cur_col} || '/' || {cap_col} AS filled "
                   f"FROM {table_sql} T WHERE {cur_col} >= {cap_col} AND NOT EXISTS "
                   f"(SELECT 1 FROM Activity_Closure A WHERE A.ac_type = ? AND A.ac_activity_id = T.{id_col}) "
                   f"ORDER BY {id_col}", (label,))
    print_table(full)
    if not full:
        return
    activity_id = ask_int("Id to close")
    if activity_id is None:
        return
    changed = db.write(
        f"INSERT OR IGNORE INTO Activity_Closure (ac_type, ac_activity_id) "
        f"SELECT ?, T.{id_col} FROM {table_sql} T WHERE T.{id_col} = ? AND T.{cur_col} >= T.{cap_col}",
        (label, activity_id))
    if changed:
        print(f"  Done: {label.lower()} {activity_id} is closed. No more bookings will be accepted.")
    else:
        print(f"  Nothing changed: {label.lower()} {activity_id} is not full, does not exist, or is already closed.")


def update_event_schedule(db):
    """Staff 8: change an event's time or location."""
    show(db, "SELECT ev_event_id AS id, ev_name, ev_location, ev_event_time FROM Event ORDER BY ev_event_id")
    event_id = ask_int("Event id")
    if event_id is None:
        return
    event = db.read("SELECT ev_name, ev_location, ev_event_time FROM Event WHERE ev_event_id = ?", (event_id,))
    if not event:
        print(f"  No event with id {event_id}.")
        return
    ev = event[0]
    field = ask_choice("Update which field?", ["Time", "Location"])
    if field == 0:
        return
    if field == 1:
        value = ask_datetime(f"New time (currently {ev['ev_event_time']})")
        sql, what = "UPDATE Event SET ev_event_time = ? WHERE ev_event_id = ?", "time"
    else:
        value = ask_text(f"New location (currently {ev['ev_location']})")
        sql, what = "UPDATE Event SET ev_location = ? WHERE ev_event_id = ?", "location"
    if value is None:
        return
    db.write(sql, (value, event_id))
    print(f"  Done: {ev['ev_name']} {what} is now {value}.")
    show(db, "SELECT ev_event_id AS id, ev_name, ev_location, ev_event_time FROM Event WHERE ev_event_id = ?",
         (event_id,))


# --------------------------------------------------------------------------
# Menus
# --------------------------------------------------------------------------
def run_menu(db, title, items):
    """
    Loops a submenu until the user picks Back.

    Args:
        items: list of (label, function) pairs; the function takes the db
    """
    while True:
        choice = ask_choice(title, [label for label, _ in items])
        if choice == 0:
            return
        try:
            items[choice - 1][1](db)
        except sq.Error as e:  # last-resort guard so a DB error never crashes the app
            print(f"  Database error: {e}")


STAFF_ITEMS = [
    ("Show an event's RSVPs or an excursion's roster", list_roster),
    ("RSVP a passenger to an event", rsvp_passenger),
    ("Dining dashboard (busiest time per venue)", dining_dashboard),
    ("Staff workload summary", staff_workload),
    ("Update an excursion's cost or capacity", update_excursion),
    ("Move a passenger to another cabin", move_passenger),
    ("Close a full excursion or event", close_full_activity),
    ("Update an event's time or location", update_event_schedule),
]


# --------------------------------------------------------------------------
# Passenger menu actions
# --------------------------------------------------------------------------
# Excursions a passenger may still book: not full and not closed by staff.
# The availability view alone is not enough, because a closed excursion whose
# capacity was raised afterwards still shows as OPEN there.
BOOKABLE_EXCURSIONS_SQL = (
    "SELECT V.ex_excursion_id AS id, V.ex_port_name AS port, V.ex_description, "
    "V.ex_excursion_date AS date, X.ex_cost AS cost, V.spots_left, V.availability "
    "FROM View_ExcursionAvailability V "
    "JOIN Excursion X ON V.ex_excursion_id = X.ex_excursion_id "
    "WHERE V.availability <> 'FULL' "
    "AND NOT EXISTS (SELECT 1 FROM Activity_Closure A "
    "WHERE A.ac_type = 'EXCURSION' AND A.ac_activity_id = V.ex_excursion_id) ")

# Each dining reservation holds its seats for 90 minutes from reservation_time.
# Parameters, in order: venue id, new start time, new start time.
SEATS_TAKEN_SQL = (
    "SELECT COALESCE(SUM(party_size), 0) AS taken FROM Reserves_Dining "
    "WHERE dv_venue_id = ? "
    "AND reservation_time < datetime(?, '+90 minutes') "
    "AND datetime(reservation_time, '+90 minutes') > ?")


def ask_passenger(db):
    """
    Asks for a passenger id and confirms that the passenger exists.

    Returns:
        the passenger's row (p_passenger_id, p_name), or None if the user
        cancelled or the id does not exist
    """
    passenger_id = ask_int("Your passenger id")
    if passenger_id is None:
        return None
    person = db.read("SELECT p_passenger_id, p_name FROM Passenger WHERE p_passenger_id = ?",
                     (passenger_id,))
    if not person:
        print(f"  No passenger with id {passenger_id}.")
        return None
    print(f"  Welcome, {person[0]['p_name']}.")
    return person[0]


def browse_excursions(db):
    """Passenger 1: list bookable excursions, optionally at one port (view + join)."""
    show(db, "SELECT DISTINCT ex_port_name AS port FROM Excursion ORDER BY ex_port_name")
    port = ask_text("Port to filter by (Enter for all ports)")
    if port is None:
        show(db, BOOKABLE_EXCURSIONS_SQL + "ORDER BY date, port")
    else:
        # NOCASE so "nassau" matches "Nassau"
        show(db, BOOKABLE_EXCURSIONS_SQL + "AND V.ex_port_name = ? COLLATE NOCASE ORDER BY date", (port,))


def book_excursion(db):
    """Passenger 2: book an excursion; trg_AfterExcursionBooking raises its count."""
    person = ask_passenger(db)
    if person is None:
        return
    show(db, BOOKABLE_EXCURSIONS_SQL + "ORDER BY date, port")
    ex_id = ask_int("Excursion id")
    if ex_id is None:
        return

    ex = db.read("SELECT ex_description, ex_capacity, ex_current_size "
                 "FROM Excursion WHERE ex_excursion_id = ?", (ex_id,))
    if not ex:
        print(f"  Rejected: no excursion with id {ex_id}.")
        return
    ex = ex[0]
    if db.read("SELECT 1 FROM Activity_Closure WHERE ac_type = 'EXCURSION' AND ac_activity_id = ?", (ex_id,)):
        print(f"  Rejected: {ex['ex_description']} has been closed.")
        return
    if ex["ex_current_size"] >= ex["ex_capacity"]:
        print(f"  Rejected: {ex['ex_description']} is full "
              f"({ex['ex_current_size']} of {ex['ex_capacity']}).")
        return
    try:
        # The WHERE repeats the space and duplicate checks inside the database.
        changed = db.write(
            "INSERT INTO Books_Excursion (p_passenger_id, ex_excursion_id) "
            "SELECT ?, X.ex_excursion_id FROM Excursion X "
            "WHERE X.ex_excursion_id = ? AND X.ex_current_size < X.ex_capacity "
            "AND NOT EXISTS (SELECT 1 FROM Books_Excursion B "
            "WHERE B.p_passenger_id = ? AND B.ex_excursion_id = X.ex_excursion_id)",
            (person["p_passenger_id"], ex_id, person["p_passenger_id"]))
    except sq.Error as e:
        print(f"  Rejected by the database: {e}")
        return
    if changed == 0:
        print(f"  You are already booked on {ex['ex_description']}.")
        return
    now = db.read("SELECT ex_current_size, ex_capacity FROM Excursion WHERE ex_excursion_id = ?", (ex_id,))[0]
    print(f"  Done: booked {ex['ex_description']}. "
          f"Excursion is now {now['ex_current_size']}/{now['ex_capacity']} (updated by trigger).")


def cancel_booking(db):
    """Passenger 3: cancel an excursion booking (DELETE); trg_AfterExcursionCancel lowers its count."""
    person = ask_passenger(db)
    if person is None:
        return
    bookings = db.read("SELECT X.ex_excursion_id AS id, X.ex_port_name AS port, X.ex_description, "
                       "X.ex_excursion_date AS date "
                       "FROM Books_Excursion B "
                       "JOIN Excursion X ON B.ex_excursion_id = X.ex_excursion_id "
                       "WHERE B.p_passenger_id = ? ORDER BY date", (person["p_passenger_id"],))
    print()
    print_table(bookings)
    if not bookings:
        print("  You have no excursion bookings to cancel.")
        return
    ex_id = ask_int("Excursion id to cancel")
    if ex_id is None:
        return
    changed = db.write("DELETE FROM Books_Excursion WHERE p_passenger_id = ? AND ex_excursion_id = ?",
                       (person["p_passenger_id"], ex_id))
    if changed == 0:
        print(f"  Nothing changed: you are not booked on excursion {ex_id}.")
        return
    now = db.read("SELECT ex_description, ex_current_size, ex_capacity FROM Excursion "
                  "WHERE ex_excursion_id = ?", (ex_id,))[0]
    print(f"  Done: cancelled {now['ex_description']}. "
          f"Excursion is now {now['ex_current_size']}/{now['ex_capacity']} (updated by trigger).")


def reserve_dining(db):
    """
    Passenger 4: reserve a table. A reservation holds its seats for 90 minutes, so
    it is accepted only if every party overlapping that window still leaves room.
    """
    person = ask_passenger(db)
    if person is None:
        return
    show(db, "SELECT dv_venue_id AS id, dv_name AS venue, dv_cuisine_type AS cuisine, "
             "dv_capacity AS seats FROM Dining_Venues ORDER BY dv_venue_id")
    venue_id = ask_int("Venue id")
    if venue_id is None:
        return
    venue = db.read("SELECT dv_name, dv_capacity FROM Dining_Venues WHERE dv_venue_id = ?", (venue_id,))
    if not venue:
        print(f"  Rejected: no venue with id {venue_id}.")
        return
    venue = venue[0]
    when = ask_datetime("Reservation time")
    if when is None:
        return
    party = ask_int(f"Party size (up to {venue['dv_capacity']})")
    if party is None:
        return
    if party > venue["dv_capacity"]:
        print(f"  Rejected: a party of {party} is larger than {venue['dv_name']}, "
              f"which seats {venue['dv_capacity']}.")
        return

    if db.read("SELECT 1 FROM Reserves_Dining WHERE p_passenger_id = ? AND dv_venue_id = ? "
               "AND reservation_time = ?", (person["p_passenger_id"], venue_id, when)):
        print(f"  You already have a reservation at {venue['dv_name']} at {when}.")
        return
    taken = db.read(SEATS_TAKEN_SQL, (venue_id, when, when))[0]["taken"]
    if party + taken > venue["dv_capacity"]:
        print(f"  Rejected: {venue['dv_name']} has {venue['dv_capacity'] - taken} of "
              f"{venue['dv_capacity']} seats free between {when} and 90 minutes later.")
        return
    # Parameters, in order: passenger, time, party, venue, then the seat check
    # (party, time, time) and the duplicate check (passenger, time).
    changed = db.write(
        "INSERT INTO Reserves_Dining (p_passenger_id, dv_venue_id, reservation_time, party_size) "
        "SELECT ?, V.dv_venue_id, ?, ? FROM Dining_Venues V WHERE V.dv_venue_id = ? "
        "AND ? + (SELECT COALESCE(SUM(R.party_size), 0) FROM Reserves_Dining R "
        "WHERE R.dv_venue_id = V.dv_venue_id "
        "AND R.reservation_time < datetime(?, '+90 minutes') "
        "AND datetime(R.reservation_time, '+90 minutes') > ?) <= V.dv_capacity "
        "AND NOT EXISTS (SELECT 1 FROM Reserves_Dining R "
        "WHERE R.p_passenger_id = ? AND R.dv_venue_id = V.dv_venue_id AND R.reservation_time = ?)",
        (person["p_passenger_id"], when, party, venue_id,
         party, when, when,
         person["p_passenger_id"], when))
    if changed == 0:
        print("  Rejected: those seats were just taken. Please choose another time.")
        return
    print(f"  Done: table for {party} at {venue['dv_name']} on {when}.")


def view_itinerary(db):
    """Passenger 5: every excursion, dining reservation, and event in one list (UNION ALL)."""
    person = ask_passenger(db)
    if person is None:
        return
    pid = person["p_passenger_id"]
    show(db, "SELECT 'EXCURSION' AS type, X.ex_description AS activity, X.ex_excursion_date AS time "
             "FROM Books_Excursion B JOIN Excursion X ON B.ex_excursion_id = X.ex_excursion_id "
             "WHERE B.p_passenger_id = ? "
             "UNION ALL "
             "SELECT 'DINING', V.dv_name || ' (party of ' || R.party_size || ')', R.reservation_time "
             "FROM Reserves_Dining R JOIN Dining_Venues V ON R.dv_venue_id = V.dv_venue_id "
             "WHERE R.p_passenger_id = ? "
             "UNION ALL "
             "SELECT 'EVENT', E.ev_name || ' @ ' || E.ev_location, E.ev_event_time "
             "FROM RSVPs_Event S JOIN Event E ON S.ev_event_id = E.ev_event_id "
             "WHERE S.p_passenger_id = ? "
             "ORDER BY time", (pid, pid, pid))


PASSENGER_ITEMS = [
    ("Browse excursions with spots left", browse_excursions),
    ("Book an excursion", book_excursion),
    ("Cancel an excursion booking", cancel_booking),
    ("Reserve a dining table", reserve_dining),
    ("View my itinerary", view_itinerary),
]


def main():
    """Opens the database, runs the main menu, and always closes the connection."""
    path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_DB
    db = DatabaseManager()
    try:
        db.connect(path)
    except sq.Error as e:
        print(f"Could not open the database: {e}")
        print("Build it first with: sh 3/build_app_db.sh")
        return 1
    try:
        while True:
            choice = ask_choice("CruiseConnect", ["Staff menu", "Passenger menu"])
            if choice == 0:
                break
            if choice == 1:
                run_menu(db, "Staff Menu", STAFF_ITEMS)
            else:
                run_menu(db, "Passenger Menu", PASSENGER_ITEMS)
    except (EOFError, KeyboardInterrupt):
        print()
    finally:
        db.close()
    print("Goodbye.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
