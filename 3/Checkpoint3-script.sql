-- ============================================================================
-- CSE 111 Fall 2026: Project Checkpoint 3 Script
-- Project Title: CruiseConnect
-- Team Members: Aksheen Rathod, Trinabh Sharma
-- File: Checkpoint3-script.sql
-- Run with:  sqlite3 Checkpoint2-dbase.sqlite3  then  .read Checkpoint3-script.sql
-- ============================================================================

-- ============================================================================
-- CHANGES SINCE CHECKPOINT 2
-- ============================================================================
-- 1. New trigger trg_AfterEventRSVP raises Event.ev_current_size when an RSVP
--    is inserted (used by the staff menu "RSVP a passenger to an event").
-- 2. New trigger trg_AfterEventRSVPCancel lowers it when an RSVP is deleted
--    (also fires on cascade deletes), so the counter never drifts.
-- 3. The Checkpoint 2 view and triggers are re-created below (idempotent) so the
--    application database has everything it relies on after one .read.
-- 4. New table Activity_Closure records excursions/events that staff closed once
--    full ("Close Full Activity"). CREATE TABLE IF NOT EXISTS keeps it re-runnable.
-- 5. New triggers trg_BlockClosedExcursion and trg_BlockClosedEvent refuse new
--    bookings/RSVPs for a closed activity, even if its capacity is raised later.
-- 6. New trigger trg_AfterExcursionCancel lowers Excursion.ex_current_size when a
--    booking is deleted (used by the passenger menu "Cancel a booking").
-- 7. View_ExcursionAvailability now reports CLOSED for closed excursions.
-- Existing tables are unchanged. The CHECK on ev_current_size rejects an RSVP to a full event.
-- ============================================================================

PRAGMA foreign_keys = ON;
.headers on
.mode column

-- ===== BEGIN SCHEMA OBJECTS (build_app_db.sh loads only this part) =====
DROP VIEW IF EXISTS View_ExcursionAvailability;
CREATE VIEW View_ExcursionAvailability AS
SELECT
    ex_excursion_id,
    ex_port_name,
    ex_description,
    ex_excursion_date,
    ex_capacity - ex_current_size AS spots_left,
    CASE
        WHEN EXISTS (SELECT 1 FROM Activity_Closure A
                     WHERE A.ac_type = 'EXCURSION' AND A.ac_activity_id = ex_excursion_id) THEN 'CLOSED'
        WHEN ex_current_size >= ex_capacity THEN 'FULL'
        WHEN ex_current_size * 100 >= ex_capacity * 80 THEN 'ALMOST FULL'
        ELSE 'OPEN'
    END AS availability
FROM Excursion;

DROP TRIGGER IF EXISTS trg_PassengerCabinMove;
CREATE TRIGGER trg_PassengerCabinMove
AFTER UPDATE OF p_cabin_id ON Passenger
FOR EACH ROW
WHEN OLD.p_cabin_id <> NEW.p_cabin_id
BEGIN
    UPDATE Cabin SET c_current_size = c_current_size - 1 WHERE c_cabin_id = OLD.p_cabin_id;
    UPDATE Cabin SET c_current_size = c_current_size + 1 WHERE c_cabin_id = NEW.p_cabin_id;
END;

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
-- New trigger 1: RSVP raises the event's count
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_AfterEventRSVP;
CREATE TRIGGER trg_AfterEventRSVP
AFTER INSERT ON RSVPs_Event
FOR EACH ROW
BEGIN
    UPDATE Event
    SET ev_current_size = ev_current_size + 1
    WHERE ev_event_id = NEW.ev_event_id;
END;

-- ----------------------------------------------------------------------------
-- New trigger 2: cancelled RSVP lowers the event's count
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_AfterEventRSVPCancel;
CREATE TRIGGER trg_AfterEventRSVPCancel
AFTER DELETE ON RSVPs_Event
FOR EACH ROW
BEGIN
    UPDATE Event
    SET ev_current_size = ev_current_size - 1
    WHERE ev_event_id = OLD.ev_event_id;
END;

-- ----------------------------------------------------------------------------
-- New trigger 3: cancelled excursion booking lowers the excursion's count
-- ----------------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_AfterExcursionCancel;
CREATE TRIGGER trg_AfterExcursionCancel
AFTER DELETE ON Books_Excursion
FOR EACH ROW
BEGIN
    UPDATE Excursion
    SET ex_current_size = ex_current_size - 1
    WHERE ex_excursion_id = OLD.ex_excursion_id;
END;
-- ----------------------------------------------------------------------------
-- New table: closed activities (no booking or RSVP is accepted once closed)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS Activity_Closure (
    ac_type VARCHAR(10) NOT NULL CHECK (ac_type IN ('EXCURSION', 'EVENT')),
    ac_activity_id INTEGER NOT NULL,
    ac_closed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (ac_type, ac_activity_id)
);

DROP TRIGGER IF EXISTS trg_BlockClosedExcursion;
CREATE TRIGGER trg_BlockClosedExcursion
BEFORE INSERT ON Books_Excursion
FOR EACH ROW
WHEN EXISTS (SELECT 1 FROM Activity_Closure
             WHERE ac_type = 'EXCURSION' AND ac_activity_id = NEW.ex_excursion_id)
BEGIN
    SELECT RAISE(ABORT, 'excursion is closed');
END;

DROP TRIGGER IF EXISTS trg_BlockClosedEvent;
CREATE TRIGGER trg_BlockClosedEvent
BEFORE INSERT ON RSVPs_Event
FOR EACH ROW
WHEN EXISTS (SELECT 1 FROM Activity_Closure
             WHERE ac_type = 'EVENT' AND ac_activity_id = NEW.ev_event_id)
BEGIN
    SELECT RAISE(ABORT, 'event is closed');
END;
-- ===== END SCHEMA OBJECTS =====

-- ----------------------------------------------------------------------------
-- Demo 1: RSVP passenger 150 to event 1 if space remains and not already RSVPed
-- ----------------------------------------------------------------------------
INSERT INTO RSVPs_Event (p_passenger_id, ev_event_id)
SELECT 150, E.ev_event_id
FROM Event E
WHERE E.ev_event_id = 1
  AND E.ev_current_size < E.ev_capacity
  AND NOT EXISTS (SELECT 1 FROM RSVPs_Event R
                  WHERE R.p_passenger_id = 150 AND R.ev_event_id = E.ev_event_id);

SELECT ev_event_id, ev_name, ev_capacity, ev_current_size FROM Event WHERE ev_event_id = 1;

-- ----------------------------------------------------------------------------
-- Demo 2: cancel that RSVP; the count drops back
-- ----------------------------------------------------------------------------
DELETE FROM RSVPs_Event WHERE p_passenger_id = 150 AND ev_event_id = 1;

SELECT ev_event_id, ev_name, ev_capacity, ev_current_size FROM Event WHERE ev_event_id = 1;

-- ----------------------------------------------------------------------------
-- Demo 3: close excursion 4 only if it is full (inserts nothing otherwise)
-- ----------------------------------------------------------------------------
INSERT OR IGNORE INTO Activity_Closure (ac_type, ac_activity_id)
SELECT 'EXCURSION', X.ex_excursion_id FROM Excursion X
WHERE X.ex_excursion_id = 4 AND X.ex_current_size >= X.ex_capacity;

SELECT ac_type, ac_activity_id FROM Activity_Closure;

-- ----------------------------------------------------------------------------
-- Demo 4: reschedule event 3 (Update Event Schedules in the staff menu)
-- ----------------------------------------------------------------------------
UPDATE Event SET ev_event_time = '2027-03-03 17:00:00', ev_location = 'Sky Deck'
WHERE ev_event_id = 3;

SELECT ev_event_id, ev_name, ev_location, ev_event_time FROM Event WHERE ev_event_id = 3;

-- ----------------------------------------------------------------------------
-- Demo 5: book passenger 140 on excursion 2, then cancel; the count goes up and back down
-- ----------------------------------------------------------------------------
INSERT INTO Books_Excursion (p_passenger_id, ex_excursion_id)
SELECT 140, X.ex_excursion_id
FROM Excursion X
WHERE X.ex_excursion_id = 2
  AND X.ex_current_size < X.ex_capacity
  AND NOT EXISTS (SELECT 1 FROM Books_Excursion B
                  WHERE B.p_passenger_id = 140 AND B.ex_excursion_id = X.ex_excursion_id);

SELECT ex_excursion_id, ex_description, ex_capacity, ex_current_size FROM Excursion WHERE ex_excursion_id = 2;

DELETE FROM Books_Excursion WHERE p_passenger_id = 140 AND ex_excursion_id = 2;

SELECT ex_excursion_id, ex_description, ex_capacity, ex_current_size FROM Excursion WHERE ex_excursion_id = 2;
