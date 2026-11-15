#!/bin/sh
# Runs the script the way the graders do, on throwaway copies of the database.
cd "$(dirname "$0")" || exit 1
DB=../1a/Checkpoint2-dbase.sqlite3
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
fail=0

cp "$DB" "$TMP/run.sqlite3"
printf '.read Checkpoint2-script.sql\n' | sqlite3 "$TMP/run.sqlite3" > "$TMP/out.txt" 2> "$TMP/err.txt"
if [ -s "$TMP/err.txt" ] || grep -q 'Error\|Parse error\|Runtime error' "$TMP/out.txt"; then
    echo "FAIL: script printed errors"; cat "$TMP/err.txt"; fail=1
else
    echo "PASS: script ran with no errors"
fi
echo "--- validation after the script"
sqlite3 "$TMP/run.sqlite3" ".read ../1a/validate.sql"

printf '.read Checkpoint2-script.sql\n' | sqlite3 "$TMP/run.sqlite3" > /dev/null 2> "$TMP/err2.txt"
if [ -s "$TMP/err2.txt" ]; then
    echo "FAIL: second run printed errors"; cat "$TMP/err2.txt"; fail=1
else
    echo "PASS: second run had no errors"
fi

echo "--- row counts per SELECT"
python3 -I test_selects.py "$DB" Checkpoint2-script.sql || fail=1

# Each of these must be rejected by a constraint.
expect_reject() {
    cp "$DB" "$TMP/neg.sqlite3"
    if printf 'PRAGMA foreign_keys=ON;\n.read Checkpoint2-script.sql\n%s\n' "$2" \
        | sqlite3 "$TMP/neg.sqlite3" 2>&1 >/dev/null | grep -q .; then
        echo "PASS: rejected: $1"
    else
        echo "FAIL: accepted: $1"; fail=1
    fi
}
echo "--- failure cases"
expect_reject "direct booking on a full excursion" "INSERT INTO Books_Excursion VALUES (140, 4, '2027-02-20 09:00:00');"
expect_reject "move into a full cabin" "UPDATE Passenger SET p_cabin_id = (SELECT c_cabin_id FROM Cabin WHERE c_current_size = c_capacity LIMIT 1) WHERE p_passenger_id = 2 AND p_cabin_id <> (SELECT c_cabin_id FROM Cabin WHERE c_current_size = c_capacity LIMIT 1);"
expect_reject "party size of zero" "INSERT INTO Reserves_Dining VALUES (1, 1, '2027-03-09 18:00:00', 0);"
expect_reject "passenger in a missing cabin" "INSERT INTO Passenger VALUES (999, 'No Cabin', 'none@example.com', NULL, 30, 9999);"

# The guarded inserts must add nothing when there is no room.
cp "$DB" "$TMP/guard.sqlite3"
guard=$(printf '.read Checkpoint2-script.sql\n' | sqlite3 "$TMP/guard.sqlite3" >/dev/null 2>&1; sqlite3 "$TMP/guard.sqlite3" "
INSERT INTO Reserves_Dining (p_passenger_id, dv_venue_id, reservation_time, party_size)
SELECT 142, 6, '2027-03-02 19:00:00', 4 FROM Dining_Venues V WHERE V.dv_venue_id = 6
AND 4 + (SELECT COALESCE(SUM(party_size),0) FROM Reserves_Dining R WHERE R.dv_venue_id = 6
 AND R.reservation_time < datetime('2027-03-02 19:00:00','+90 minutes')
 AND datetime(R.reservation_time,'+90 minutes') > '2027-03-02 19:00:00') <= V.dv_capacity;
SELECT COUNT(*) FROM Reserves_Dining WHERE p_passenger_id = 142 AND dv_venue_id = 6;")
[ "$guard" = "0" ] && echo "PASS: dining guard refused a full time" || { echo "FAIL: dining guard"; fail=1; }

exit $fail
