#!/usr/bin/env python3
"""Runs the script block by block on a temporary copy and reports what each statement did."""
import re
import shutil
import sqlite3
import sys
import tempfile
from pathlib import Path

db_path, script_path = sys.argv[1], sys.argv[2]
text = Path(script_path).read_text()
text = text[text.index("-- SECTION 1: SIMPLE STATEMENTS (Statements"):]
parts = re.split(r"^-- Statement (\d\d): (.*)$", text, flags=re.M)

failed = False
with tempfile.TemporaryDirectory() as tmp:
    copy = Path(tmp) / "copy.sqlite3"
    shutil.copy(db_path, copy)
    con = sqlite3.connect(copy)
    con.execute("PRAGMA foreign_keys = ON")
    for number, title, body in zip(parts[1::3], parts[2::3], parts[3::3]):
        sql = "\n".join(line for line in body.splitlines() if not line.startswith("--")).strip()
        if sql.upper().startswith(("SELECT", "WITH")):
            count = len(con.execute(sql).fetchall())
            result = f"{count} rows"
            failed = failed or count == 0
        elif sql.upper().startswith(("INSERT", "UPDATE", "DELETE")):
            result = f"{con.execute(sql).rowcount} rows changed"
            failed = failed or result.startswith("0 ")
        else:
            con.executescript(sql)
            result = "created"
        print(f"{number}  {result:<18} {title}")
    con.commit()
print(f"Statements checked: {len(parts) // 3}")
sys.exit(1 if failed else 0)
