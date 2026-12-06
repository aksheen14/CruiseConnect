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
-- No tables changed. The CHECK on ev_current_size rejects an RSVP to a full event.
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
