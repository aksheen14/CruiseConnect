#!/bin/sh
# Runs Checkpoint3-script.sql the way graders do (.read on the Checkpoint 2 db).
cd "$(dirname "$0")" || exit 1
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
fail=0
cp ../1a/Checkpoint2-dbase.sqlite3 "$TMP/run.sqlite3"
for i in 1 2; do
  printf '.read Checkpoint3-script.sql\n' | sqlite3 "$TMP/run.sqlite3" > "$TMP/out$i.txt" 2> "$TMP/err$i.txt"
  if [ -s "$TMP/err$i.txt" ]; then echo "FAIL: run $i printed errors"; cat "$TMP/err$i.txt"; fail=1
  else echo "PASS: run $i no errors"; fi
done
cat "$TMP/out1.txt"
echo "--- validation"; sqlite3 "$TMP/run.sqlite3" ".read ../1a/validate.sql"
# full event must reject an RSVP
cp ../1a/Checkpoint2-dbase.sqlite3 "$TMP/neg.sqlite3"
sqlite3 "$TMP/neg.sqlite3" ".read Checkpoint3-script.sql" >/dev/null 2>&1
if printf 'PRAGMA foreign_keys=ON;\nUPDATE Event SET ev_current_size=ev_capacity WHERE ev_event_id=2;\nINSERT INTO RSVPs_Event(p_passenger_id,ev_event_id) VALUES (150,2);\n' | sqlite3 "$TMP/neg.sqlite3" 2>&1 | grep -q .; then
  echo "PASS: RSVP to full event rejected"; else echo "FAIL: full event accepted RSVP"; fail=1; fi
# a closed excursion must refuse bookings even after its capacity is raised
if printf 'PRAGMA foreign_keys=ON;\nUPDATE Excursion SET ex_capacity=ex_capacity+5 WHERE ex_excursion_id=4;\nINSERT INTO Books_Excursion(p_passenger_id,ex_excursion_id) VALUES (150,4);\n' | sqlite3 "$TMP/neg.sqlite3" 2>&1 | grep -q 'closed'; then
  echo "PASS: closed excursion refuses bookings"; else echo "FAIL: closed excursion accepted a booking"; fail=1; fi
exit $fail
