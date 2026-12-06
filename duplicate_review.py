"""Read-only duplicate review. Run python duplicate_review.py [database.sqlite].
Without a path, exercise tenant separation and shared-number handling in memory.
"""
import re
import sqlite3
import sys
from collections import defaultdict
from difflib import SequenceMatcher
from itertools import combinations
from pathlib import Path


def candidates(db):
    blocks = defaultdict(dict)
    rows = db.execute("""
        SELECT c.user_id, c.contact_id, c.first_name, c.last_name, p.phone_number
        FROM contacts c JOIN phone_numbers p USING (contact_id)
    """)
    for owner, key, first, last, phone in rows:
        digits = re.sub(r"\D", "", phone or "")
        if len(digits) >= 7:
            blocks[owner, digits][key] = f"{first} {last or ''}".strip().casefold()
    pairs = set()
    for names in blocks.values():
        for left, right in combinations(sorted(names), 2):
            score = SequenceMatcher(None, names[left], names[right]).ratio()
            if score >= 0.8:
                pairs.add((left, right, round(score, 3)))
    return sorted(pairs, key=lambda row: (-row[2], row[:2]))


if __name__ == "__main__":
    if len(sys.argv) > 1:
        uri = Path(sys.argv[1]).resolve().as_uri() + "?mode=ro"
        with sqlite3.connect(uri, uri=True) as connection:
            for pair in candidates(connection):
                print(*pair)
    else:
        db = sqlite3.connect(":memory:")
        db.executescript("""
            CREATE TABLE contacts(user_id, contact_id, first_name, last_name);
            CREATE TABLE phone_numbers(contact_id, phone_number);
            INSERT INTO contacts VALUES (1,1,'Riya','Sen'), (1,2,'Ria','Sen'),
                (2,3,'Riya','Sen'), (1,4,'Alex','Ray');
            INSERT INTO phone_numbers VALUES (1,'555-1234'), (2,'5551234'),
                (3,'5551234'), (4,'5551234'), (2,'555-1234');
        """)
        assert candidates(db) == [(1, 2, 0.933)]
        print("Duplicate review fixture passed")
