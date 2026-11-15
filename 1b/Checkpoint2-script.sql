-- ============================================================================
-- CSE 111 Fall 2026: Project Checkpoint 2 Script
-- Project Title: CruiseConnect
-- Team Members: Aksheen Rathod, Trinabh Sharma
-- File: Checkpoint2-script.sql
-- ============================================================================

-- ============================================================================
-- SCHEMA MODIFICATIONS SINCE CHECKPOINT 1
-- ============================================================================
-- 1. Removed the leftover Excursions table. Its primary key named a column that
--    did not exist, and Books_Excursion already represents that relationship.
-- 2. Corrected two foreign keys: Passenger now references Cabin (was Cabins) and
--    Reserves_Dining now references Dining_Venues (was DiningVenue).
-- 3. Removed Dining_Venues.dv_current_size. Occupancy changes through the day, so
--    it is now calculated from Reserves_Dining. Each reservation occupies its
--    venue for 90 minutes, and dv_capacity is the seats available at one time.
-- 4. Added CHECK constraints on capacities, current sizes, excursion cost, and
--    party size.
-- 5. Added ON DELETE CASCADE to the foreign keys of the three junction tables.
-- 6. Added indexes on Books_Excursion(ex_excursion_id),
--    Reserves_Dining(dv_venue_id, reservation_time), and RSVPs_Event(ev_event_id).
-- 7. This script adds the View_ExcursionAvailability view and the
--    trg_PassengerCabinMove and trg_AfterExcursionBooking triggers.
-- ============================================================================

-- ============================================================================
-- MEMBER CONTRIBUTIONS SUMMARY (GROUPED AT THE TOP)
-- ============================================================================
-- SECTION 1: SIMPLE STATEMENTS
-- Statement 01: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 02: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 03: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 04: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 05: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 06: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 07: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 08: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 09: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 10: Aksheen Rathod: 50%, Trinabh Sharma: 50%
--
-- SECTION 2: INTERMEDIATE STATEMENTS
-- Statement 11: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 12: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 13: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 14: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 15: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 16: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 17: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 18: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 19: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 20: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 21: Aksheen Rathod: 50%, Trinabh Sharma: 50%
--
-- SECTION 3: COMPLEX STATEMENTS
-- Statement 22: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 23: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 24: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 25: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 26: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 27: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 28: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 29: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 30: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 31: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 32: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 33: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 34: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 35: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- Statement 36: Aksheen Rathod: 50%, Trinabh Sharma: 50%
-- ============================================================================

PRAGMA foreign_keys = ON;
.headers on
.mode column


-- ============================================================================
-- SECTION 1: SIMPLE STATEMENTS (Statements 1 to 10)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 01: Excursions at One Port
-- Explanation: Retrieve every excursion offered in Nassau with its date and cost,
--              listed by date and then by lowest cost.
-- ----------------------------------------------------------------------------
SELECT ex_excursion_id, ex_description, ex_excursion_date, ex_cost
FROM Excursion
WHERE ex_port_name = 'Nassau'
ORDER BY ex_excursion_date, ex_cost;

-- ----------------------------------------------------------------------------
-- Statement 02: Passengers by Email Domain
-- Explanation: Find the names and email addresses of all passengers whose email
--              address ends in gmail.com.
-- ----------------------------------------------------------------------------
SELECT p_name, p_email
FROM Passenger
WHERE p_email LIKE '%@gmail.com'
ORDER BY p_name;

-- ----------------------------------------------------------------------------
-- Statement 03: Distinct Cuisine Types
-- Explanation: List each unique cuisine type served by the ship's dining venues
--              in alphabetical order.
-- ----------------------------------------------------------------------------
SELECT DISTINCT dv_cuisine_type
FROM Dining_Venues
ORDER BY dv_cuisine_type;

-- ----------------------------------------------------------------------------
-- Statement 04: Ship-Wide Cabin Metrics
-- Explanation: Compute the number of cabins, total beds, total occupants, and
--              average occupants per cabin across the whole ship.
-- ----------------------------------------------------------------------------
SELECT
    COUNT(*) AS total_cabins,
    SUM(c_capacity) AS total_beds,
    SUM(c_current_size) AS total_occupants,
    ROUND(AVG(c_current_size), 2) AS avg_occupants_per_cabin
FROM Cabin;

-- ----------------------------------------------------------------------------
-- Statement 05: Most Expensive Excursions
-- Explanation: Retrieve the five excursions with the highest cost, listed from
--              most to least expensive.
-- ----------------------------------------------------------------------------
SELECT ex_description, ex_port_name, ex_cost
FROM Excursion
ORDER BY ex_cost DESC
LIMIT 5;

-- ----------------------------------------------------------------------------
-- Statement 06: Add a Staff Member
-- Explanation: Insert a new entertainment officer into the Staff table, letting
--              SQLite assign the staff ID.
-- ----------------------------------------------------------------------------
INSERT INTO Staff (s_name, s_role, s_department)
VALUES ('Rowan Ellis', 'Entertainment Officer', 'Entertainment');

-- ----------------------------------------------------------------------------
-- Statement 07: Add an Event
-- Explanation: Insert a new movie night event with no attendees yet, managed by
--              entertainment officer 10.
-- ----------------------------------------------------------------------------
INSERT INTO Event (ev_name, ev_location, ev_event_time, ev_capacity, ev_staff_id)
VALUES ('Movie Under the Stars', 'Lido Deck', '2027-03-04 21:00:00', 50, 10);

-- ----------------------------------------------------------------------------
-- Statement 08: Change an Event Location
-- Explanation: Move the Comedy Night event to the Grand Theater by updating its
--              location.
-- ----------------------------------------------------------------------------
UPDATE Event
SET ev_location = 'Grand Theater'
WHERE ev_name = 'Comedy Night';

-- ----------------------------------------------------------------------------
-- Statement 09: Change an Excursion Cost
-- Explanation: Set the cost of excursion 1 to $125.99.
-- ----------------------------------------------------------------------------
UPDATE Excursion
SET ex_cost = 125.99
WHERE ex_excursion_id = 1;

-- ----------------------------------------------------------------------------
-- Statement 10: Delete an Event
-- Explanation: Remove the Origami Workshop event, which has no RSVPs, from the
--              Event table.
-- ----------------------------------------------------------------------------
DELETE FROM Event
WHERE ev_name = 'Origami Workshop';


-- ============================================================================
-- SECTION 2: INTERMEDIATE STATEMENTS (Statements 11 to 21)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 11: Passenger Cabin Directory
-- Explanation: Join passengers to their cabins and the staff member who looks
--              after each cabin, sorted by deck and cabin number.
-- ----------------------------------------------------------------------------
SELECT P.p_name, C.c_cabin_number, C.c_deck, S.s_name AS cabin_staff
FROM Passenger P
JOIN Cabin C ON P.p_cabin_id = C.c_cabin_id
JOIN Staff S ON C.c_staff_id = S.s_staff_id
ORDER BY C.c_deck, C.c_cabin_number, P.p_name;

-- ----------------------------------------------------------------------------
-- Statement 12: Excursion Roster
-- Explanation: List the passengers booked on excursion 4 by joining bookings to
--              passengers and excursions.
-- ----------------------------------------------------------------------------
SELECT X.ex_description, P.p_name, P.p_phone, B.booking_date
FROM Books_Excursion B
JOIN Passenger P ON B.p_passenger_id = P.p_passenger_id
JOIN Excursion X ON B.ex_excursion_id = X.ex_excursion_id
WHERE X.ex_excursion_id = 4
ORDER BY P.p_name;

-- ----------------------------------------------------------------------------
-- Statement 13: Dining Reservations with Venue Details
-- Explanation: Show each dining reservation with the passenger's name, the venue,
--              its cuisine type, and the party size.
-- ----------------------------------------------------------------------------
SELECT V.dv_name, V.dv_cuisine_type, R.reservation_time, P.p_name, R.party_size
FROM Reserves_Dining R
JOIN Dining_Venues V ON R.dv_venue_id = V.dv_venue_id
JOIN Passenger P ON R.p_passenger_id = P.p_passenger_id
ORDER BY V.dv_name, R.reservation_time, P.p_name;

-- ----------------------------------------------------------------------------
-- Statement 14: Passengers with No Excursions
-- Explanation: Use a left outer join and a NULL filter to find passengers who
--              have not booked any excursion.
-- ----------------------------------------------------------------------------
SELECT P.p_passenger_id, P.p_name
FROM Passenger P
LEFT JOIN Books_Excursion B ON P.p_passenger_id = B.p_passenger_id
WHERE B.ex_excursion_id IS NULL
ORDER BY P.p_passenger_id;

-- ----------------------------------------------------------------------------
-- Statement 15: Popular Events
-- Explanation: Count the RSVPs for each event and keep only the events with at
--              least 20 RSVPs, most popular first.
-- ----------------------------------------------------------------------------
SELECT E.ev_name, COUNT(*) AS total_rsvps
FROM Event E
JOIN RSVPs_Event R ON E.ev_event_id = R.ev_event_id
GROUP BY E.ev_event_id, E.ev_name
HAVING COUNT(*) >= 20
ORDER BY total_rsvps DESC, E.ev_name;

-- ----------------------------------------------------------------------------
-- Statement 16: Workload per Staff Member
-- Explanation: Count the cabins, excursions, venues, and events managed by each
--              staff member, using left joins so staff who manage nothing appear.
-- ----------------------------------------------------------------------------
SELECT
    S.s_name,
    S.s_role,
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
ORDER BY S.s_staff_id;

-- ----------------------------------------------------------------------------
-- Statement 17: Excursion Revenue by Port
-- Explanation: Calculate the number of bookings and total booking revenue at each
--              port, highest revenue first.
-- ----------------------------------------------------------------------------
SELECT X.ex_port_name, COUNT(*) AS bookings, ROUND(SUM(X.ex_cost), 2) AS total_revenue
FROM Excursion X
JOIN Books_Excursion B ON X.ex_excursion_id = B.ex_excursion_id
GROUP BY X.ex_port_name
ORDER BY total_revenue DESC;

-- ----------------------------------------------------------------------------
-- Statement 18: Excursions Priced Above Average
-- Explanation: Use a scalar subquery to find excursions costing more than the
--              average cost of all excursions.
-- ----------------------------------------------------------------------------
SELECT ex_description, ex_cost
FROM Excursion
WHERE ex_cost > (SELECT AVG(ex_cost) FROM Excursion)
ORDER BY ex_cost DESC;

-- ----------------------------------------------------------------------------
-- Statement 19: Decks with High Occupancy
-- Explanation: Calculate the percentage of beds occupied on each deck and keep
--              only decks that are at least 85% occupied.
-- ----------------------------------------------------------------------------
SELECT
    C.c_deck,
    SUM(C.c_current_size) AS occupants,
    SUM(C.c_capacity) AS beds,
    ROUND(SUM(C.c_current_size) * 100.0 / SUM(C.c_capacity), 1) AS occupancy_pct
FROM Cabin C
GROUP BY C.c_deck
HAVING SUM(C.c_current_size) * 100.0 / SUM(C.c_capacity) >= 85
ORDER BY occupancy_pct DESC;

-- ----------------------------------------------------------------------------
-- Statement 20: Discount Underbooked Excursions
-- Explanation: Reduce the cost by 10% for every excursion that is less than 25%
--              full.
-- ----------------------------------------------------------------------------
UPDATE Excursion
SET ex_cost = ROUND(ex_cost * 0.90, 2)
WHERE ex_current_size * 4 < ex_capacity;

-- ----------------------------------------------------------------------------
-- Statement 21: Passengers with Larger-than-Average Parties
-- Explanation: Use a subquery with IN to find passengers who have a reservation
--              with a party size above the average party size.
-- ----------------------------------------------------------------------------
SELECT p_passenger_id, p_name
FROM Passenger
WHERE p_passenger_id IN (
    SELECT p_passenger_id
    FROM Reserves_Dining
    WHERE party_size > (SELECT AVG(party_size) FROM Reserves_Dining)
)
ORDER BY p_passenger_id;


-- ============================================================================
-- SECTION 3: COMPLEX STATEMENTS (Statements 22 to 36)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 22: Passengers with No Activity
-- Explanation: Use correlated NOT EXISTS subqueries to find passengers with no
--              excursion booking, dining reservation, or event RSVP.
-- ----------------------------------------------------------------------------
SELECT P.p_passenger_id, P.p_name, P.p_email
FROM Passenger P
WHERE NOT EXISTS (SELECT 1 FROM Books_Excursion B WHERE B.p_passenger_id = P.p_passenger_id)
  AND NOT EXISTS (SELECT 1 FROM Reserves_Dining R WHERE R.p_passenger_id = P.p_passenger_id)
  AND NOT EXISTS (SELECT 1 FROM RSVPs_Event V WHERE V.p_passenger_id = P.p_passenger_id)
ORDER BY P.p_passenger_id;

-- ----------------------------------------------------------------------------
-- Statement 23: Passengers Who Booked Every Excursion at a Port
-- Explanation: Use relational division with double NOT EXISTS to find passengers
--              for whom no Cozumel excursion remains unbooked.
-- ----------------------------------------------------------------------------
SELECT P.p_passenger_id, P.p_name
FROM Passenger P
WHERE NOT EXISTS (
    SELECT 1
    FROM Excursion X
    WHERE X.ex_port_name = 'Cozumel'
      AND NOT EXISTS (
          SELECT 1
          FROM Books_Excursion B
          WHERE B.p_passenger_id = P.p_passenger_id
            AND B.ex_excursion_id = X.ex_excursion_id
      )
)
ORDER BY P.p_passenger_id;

-- ----------------------------------------------------------------------------
-- Statement 24: Passengers with Both an Excursion and an Event
-- Explanation: Use INTERSECT to find passengers who have both an excursion
--              booking and an event RSVP.
-- ----------------------------------------------------------------------------
SELECT P.p_passenger_id, P.p_name
FROM Passenger P
JOIN Books_Excursion B ON P.p_passenger_id = B.p_passenger_id
INTERSECT
SELECT P.p_passenger_id, P.p_name
FROM Passenger P
JOIN RSVPs_Event V ON P.p_passenger_id = V.p_passenger_id;

-- ----------------------------------------------------------------------------
-- Statement 25: Combined Passenger Itinerary
-- Explanation: Use UNION ALL to combine the excursions, dining reservations, and
--              events of passenger 1 into one list.
-- ----------------------------------------------------------------------------
SELECT 'EXCURSION' AS activity_type, X.ex_description AS activity, X.ex_excursion_date AS activity_time
FROM Books_Excursion B
JOIN Excursion X ON B.ex_excursion_id = X.ex_excursion_id
WHERE B.p_passenger_id = 1
UNION ALL
SELECT 'DINING', V.dv_name, R.reservation_time
FROM Reserves_Dining R
JOIN Dining_Venues V ON R.dv_venue_id = V.dv_venue_id
WHERE R.p_passenger_id = 1
UNION ALL
SELECT 'EVENT', E.ev_name, E.ev_event_time
FROM RSVPs_Event S
JOIN Event E ON S.ev_event_id = E.ev_event_id
WHERE S.p_passenger_id = 1
ORDER BY activity_time;

-- ----------------------------------------------------------------------------
-- Statement 26: Event Attendees with No Dining Reservation
-- Explanation: Use EXCEPT to find passengers who have an event RSVP but no dining
--              reservation.
-- ----------------------------------------------------------------------------
SELECT P.p_passenger_id, P.p_name
FROM Passenger P
JOIN RSVPs_Event V ON P.p_passenger_id = V.p_passenger_id
EXCEPT
SELECT P.p_passenger_id, P.p_name
FROM Passenger P
JOIN Reserves_Dining R ON P.p_passenger_id = R.p_passenger_id;

-- ----------------------------------------------------------------------------
-- Statement 27: Excursion Spending per Cabin
-- Explanation: Use a CTE to total each passenger's excursion spending, then add
--              those totals by cabin and list the 10 highest-spending cabins.
-- ----------------------------------------------------------------------------
WITH PassengerSpend AS (
    SELECT B.p_passenger_id, SUM(X.ex_cost) AS spend
    FROM Books_Excursion B
    JOIN Excursion X ON B.ex_excursion_id = X.ex_excursion_id
    GROUP BY B.p_passenger_id
)
SELECT C.c_cabin_number, C.c_deck, ROUND(SUM(PS.spend), 2) AS cabin_spend
FROM PassengerSpend PS
JOIN Passenger P ON PS.p_passenger_id = P.p_passenger_id
JOIN Cabin C ON P.p_cabin_id = C.c_cabin_id
GROUP BY C.c_cabin_id, C.c_cabin_number, C.c_deck
ORDER BY cabin_spend DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- Statement 28: Excursions Ranked by Demand Within Each Port
-- Explanation: Use the DENSE_RANK window function, partitioned by port, to rank
--              excursions by their number of bookings.
-- ----------------------------------------------------------------------------
SELECT
    ex_port_name,
    ex_description,
    ex_current_size,
    DENSE_RANK() OVER (
        PARTITION BY ex_port_name
        ORDER BY ex_current_size DESC
    ) AS demand_rank
FROM Excursion
ORDER BY ex_port_name, demand_rank, ex_description;

-- ----------------------------------------------------------------------------
-- Statement 29: Excursion Availability View
-- Explanation: Create a view that shows each excursion's remaining spots and uses
--              CASE to label it OPEN, ALMOST FULL (at least 80% full), or FULL.
-- ----------------------------------------------------------------------------
DROP VIEW IF EXISTS View_ExcursionAvailability;

CREATE VIEW View_ExcursionAvailability AS
SELECT
    ex_excursion_id,
    ex_port_name,
    ex_description,
    ex_excursion_date,
    ex_capacity - ex_current_size AS spots_left,
    CASE
        WHEN ex_current_size >= ex_capacity THEN 'FULL'
        WHEN ex_current_size * 100 >= ex_capacity * 80 THEN 'ALMOST FULL'
        ELSE 'OPEN'
    END AS availability
FROM Excursion;

-- ----------------------------------------------------------------------------
-- Statement 30: Query the Availability View
-- Explanation: Query the view to list excursions that are not full, with the most
--              remaining spots first.
-- ----------------------------------------------------------------------------
SELECT ex_description, ex_excursion_date, spots_left, availability
FROM View_ExcursionAvailability
WHERE availability <> 'FULL'
ORDER BY spots_left DESC, ex_description;

-- ----------------------------------------------------------------------------
-- Statement 31: Cabin Move Trigger
-- Explanation: Create a multi-action trigger that, when a passenger changes
--              cabins, lowers the old cabin's count and raises the new cabin's.
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_PassengerCabinMove;

CREATE TRIGGER trg_PassengerCabinMove
AFTER UPDATE OF p_cabin_id ON Passenger
FOR EACH ROW
WHEN OLD.p_cabin_id <> NEW.p_cabin_id
BEGIN
    UPDATE Cabin SET c_current_size = c_current_size - 1 WHERE c_cabin_id = OLD.p_cabin_id;
    UPDATE Cabin SET c_current_size = c_current_size + 1 WHERE c_cabin_id = NEW.p_cabin_id;
END;

-- ----------------------------------------------------------------------------
-- Statement 32: Move a Passenger to a New Cabin
-- Explanation: Reassign passenger 1 to cabin 60, which fires the cabin move
--              trigger so both cabin counts stay correct.
-- ----------------------------------------------------------------------------
UPDATE Passenger
SET p_cabin_id = 60
WHERE p_passenger_id = 1;

-- ----------------------------------------------------------------------------
-- Statement 33: Excursion Booking Trigger
-- Explanation: Create a trigger that adds one to an excursion's current size
--              whenever a new booking is inserted.
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_AfterExcursionBooking;

CREATE TRIGGER trg_AfterExcursionBooking
AFTER INSERT ON Books_Excursion
FOR EACH ROW
BEGIN
    UPDATE Excursion
    SET ex_current_size = ex_current_size + 1
    WHERE ex_excursion_id = NEW.ex_excursion_id;
END;

-- ----------------------------------------------------------------------------
-- Statement 34: Book an Excursion if Space Remains
-- Explanation: Book passenger 140 on excursion 2 only if it has space and the
--              booking does not already exist, inserting nothing otherwise.
-- ----------------------------------------------------------------------------
INSERT INTO Books_Excursion (p_passenger_id, ex_excursion_id, booking_date)
SELECT 140, X.ex_excursion_id, '2027-02-20 09:00:00'
FROM Excursion X
WHERE X.ex_excursion_id = 2
  AND X.ex_current_size < X.ex_capacity
  AND NOT EXISTS (
      SELECT 1
      FROM Books_Excursion B
      WHERE B.p_passenger_id = 140
        AND B.ex_excursion_id = X.ex_excursion_id
  );

-- ----------------------------------------------------------------------------
-- Statement 35: Peak Dining Occupancy per Venue
-- Explanation: Use a CTE to count the people seated at each reservation start,
--              counting parties for 90 minutes, then use ROW_NUMBER to show each
--              venue's busiest time against its capacity.
-- ----------------------------------------------------------------------------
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
    SELECT
        dv_venue_id,
        reservation_time,
        people_seated,
        ROW_NUMBER() OVER (
            PARTITION BY dv_venue_id
            ORDER BY people_seated DESC, reservation_time
        ) AS slot_rank
    FROM SlotOccupancy
)
SELECT V.dv_name, V.dv_capacity, RS.reservation_time AS busiest_time, RS.people_seated
FROM RankedSlots RS
JOIN Dining_Venues V ON RS.dv_venue_id = V.dv_venue_id
WHERE RS.slot_rank = 1
ORDER BY V.dv_venue_id;

-- ----------------------------------------------------------------------------
-- Statement 36: Reserve Dining if Seats Remain
-- Explanation: Reserve 4 seats for passenger 141 at venue 6 only if all parties
--              overlapping the 90-minute window leave room; counting them all may
--              reject a party that would fit, but it can never overbook.
-- ----------------------------------------------------------------------------
INSERT INTO Reserves_Dining (p_passenger_id, dv_venue_id, reservation_time, party_size)
SELECT 141, V.dv_venue_id, '2027-03-02 21:00:00', 4
FROM Dining_Venues V
WHERE V.dv_venue_id = 6
  AND 4 + (
      SELECT COALESCE(SUM(R.party_size), 0)
      FROM Reserves_Dining R
      WHERE R.dv_venue_id = V.dv_venue_id
        AND R.reservation_time < datetime('2027-03-02 21:00:00', '+90 minutes')
        AND datetime(R.reservation_time, '+90 minutes') > '2027-03-02 21:00:00'
  ) <= V.dv_capacity
  AND NOT EXISTS (
      SELECT 1
      FROM Reserves_Dining R
      WHERE R.p_passenger_id = 141
        AND R.dv_venue_id = V.dv_venue_id
        AND R.reservation_time = '2027-03-02 21:00:00'
  );
