"""Creates a synthetic merchant onboarding file. No real company or customer data."""
import csv, random
from datetime import datetime, timedelta
from pathlib import Path

random.seed(42)
START, END = datetime(2026, 7, 1), datetime(2026, 12, 23)
TYPES = {"Retail": .35, "Restaurant": .25, "E-commerce": .22, "Services": .18}
REGIONS = {"Northeast": .22, "Southeast": .28, "Midwest": .22, "West": .28}
rows = []
for i in range(1, 10001):
    mtype = random.choices(list(TYPES), TYPES.values())[0]
    region = random.choices(list(REGIONS), REGIONS.values())[0]
    sub = START + timedelta(seconds=random.randrange(int((END - START).total_seconds())))
    fail_p = .066 + (.040 if mtype == "E-commerce" else 0)
    failed = random.random() < fail_p
    hours = random.lognormvariate(1.0, .85)
    if region == "West": hours *= 1.35
    if sub.weekday() >= 5: hours *= 1.7
    if failed: hours *= 1.8
    done = sub + timedelta(hours=max(hours, .1))
    status, reason = ("Failed" if failed else "Activated"), ""
    if done >= END:
        status, done = "Pending", None
    elif failed:
        w = [30, 22, 26, 13, 9]
        if mtype == "E-commerce": w = [20, 48, 15, 12, 5]
        if mtype == "Retail": w = [28, 12, 42, 10, 8]
        reason = random.choices(["Validation", "API error", "Missing data", "Timeout", "Other"], w)[0]
    f = "%Y-%m-%d %H:%M:%S"
    rows.append([f"APP{i:06d}", f"M{i:06d}", f"Demo Merchant {i:05d}", mtype, region,
                 sub.strftime(f), done.strftime(f) if done else "", status, reason])
# Deliberate quality problems for the cleaning step
for r in random.sample(rows, 900): r[3] = random.choice([r[3].upper(), r[3].lower(), f"  {r[3]} "])
for r in random.sample(rows, 120): r[4] = ""
rows += [list(r) for r in random.sample(rows, 150)]
random.shuffle(rows)
with open(Path(__file__).parent / "merchant_applications_raw.csv", "w", newline="") as fh:
    w = csv.writer(fh)
    w.writerow("application_id merchant_id merchant_name merchant_type region submitted_at completed_at status failure_reason".split())
    w.writerows(rows)
