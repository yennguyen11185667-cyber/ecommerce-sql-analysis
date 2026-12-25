"""Run every file in sql/ and save each result as CSV in results/."""
from pathlib import Path
import sqlite3

import pandas as pd

ROOT = Path(__file__).resolve().parents[1]

with sqlite3.connect(f"file:{ROOT / 'data' / 'shop.db'}?mode=ro", uri=True) as con:
    for f in sorted((ROOT / "sql").glob("*.sql")):
        df = pd.read_sql(f.read_text(encoding="utf-8"), con)
        df.to_csv(ROOT / "results" / f"{f.stem}.csv", index=False)
        print(f"\n== {f.stem} ==\n{df.head(14).to_string(index=False)}")
