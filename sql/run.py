"""Load the sample into SQLite, check the report totals and print each query."""
import csv
import sqlite3
from pathlib import Path
from statistics import median

SQL = Path(__file__).resolve().parent
CSV = SQL.parent / "data" / "merchant_applications_raw.csv"


def load(db):
    with CSV.open(encoding="utf-8", newline="") as source:
        rows = csv.reader(source)
        columns = next(rows)
        db.execute("""CREATE TABLE raw_applications (
            application_id TEXT, merchant_id TEXT, merchant_name TEXT, merchant_type TEXT,
            region TEXT, submitted_at TEXT, completed_at TEXT, status TEXT, failure_reason TEXT
        )""")
        if columns != [col[1] for col in db.execute("PRAGMA table_info(raw_applications)")]:
            raise ValueError("CSV header differs from the expected nine columns")
        db.executemany("INSERT INTO raw_applications VALUES (?,?,?,?,?,?,?,?,?)", rows)
    db.executescript((SQL / "01_clean_and_model.sql").read_text(encoding="utf-8"))


def check(db):
    counts = db.execute("""
        SELECT COUNT(*), COUNT(DISTINCT application_id), SUM(region='Unknown'),
               SUM(status='Activated'), SUM(status='Failed'), SUM(status='Pending'),
               SUM(sla_result='Met'), SUM(sla_result='Breached'), SUM(sla_result='Open'),
               SUM(region='West' AND day_type='Weekend' AND sla_result='Breached')
        FROM application_metrics
    """).fetchone()
    if counts != (10000, 10000, 120, 9220, 772, 8, 9811, 181, 8, 56):
        raise ValueError(f"Unexpected sample counts {counts}")
    hours = [row[0] for row in db.execute(
        "SELECT processing_hours FROM application_metrics WHERE status='Activated'"
    )]
    if (round(sum(hours) / len(hours), 2), round(median(hours), 2)) != (5.11, 3.36):
        raise ValueError("Activation times differ from the report")
    print("Sample checks passed. Median activation time is 3.36 hours.")


def main():
    if sqlite3.sqlite_version_info < (3, 38):
        raise RuntimeError("SQLite 3.38 or newer is required for unixepoch()")
    with sqlite3.connect(":memory:") as db:
        load(db)
        check(db)
        statement = ""
        for line in (SQL / "02_analysis_queries.sql").read_text(encoding="utf-8").splitlines(True):
            statement += line
            if sqlite3.complete_statement(statement):
                result = db.execute(statement)
                print()
                print(*(col[0] for col in result.description), sep=" | ")
                for row in result:
                    print(*row, sep=" | ")
                statement = ""


if __name__ == "__main__":
    main()
