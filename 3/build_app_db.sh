#!/bin/sh
# Builds Checkpoint3-dbase.sqlite3 (the file the app opens) from the Checkpoint 2
# database plus the schema-object section of Checkpoint3-script.sql.
set -e
cd "$(dirname "$0")"
rm -f Checkpoint3-dbase.sqlite3
cp ../1a/Checkpoint2-dbase.sqlite3 Checkpoint3-dbase.sqlite3
sed -n '/BEGIN SCHEMA OBJECTS/,/END SCHEMA OBJECTS/p' Checkpoint3-script.sql | sqlite3 -bail Checkpoint3-dbase.sqlite3
echo "Built Checkpoint3-dbase.sqlite3"
