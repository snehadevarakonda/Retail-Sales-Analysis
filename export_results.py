"""Run the numbered queries on a read-only SQLite connection."""
import csv
import re
import sqlite3
import sys
from datetime import datetime
from pathlib import Path

if len(sys.argv) != 2:
    raise SystemExit('Usage: python export_results.py "path/to/retail_sales.db"')
db = Path(sys.argv[1]).resolve(strict=True)
script = Path(__file__).with_name('retail_analysis.sql').read_text(encoding='utf-8')
out = Path('results_' + datetime.now().strftime('%Y%m%d_%H%M%S_%f'))
out.mkdir()
connection = sqlite3.connect(db.as_uri() + '?mode=ro', uri=True)
try:
    for block in re.split(r'(?m)(?=^-- [0-9]{2}\. )', script)[1:]:
        number = block[3:5]
        cur = connection.execute(block)
        rows = cur.fetchall()
        with (out / (number + '.csv')).open('w', newline='', encoding='utf-8-sig') as f:
            writer = csv.writer(f)
            writer.writerow([c[0] for c in cur.description])
            writer.writerows(rows)
        print(block.splitlines()[0], len(rows), 'rows')
finally:
    connection.close()
print(out.resolve())
