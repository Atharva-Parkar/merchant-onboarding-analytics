# Merchant onboarding analytics

How often do merchants get a decision within 24 hours, and how often do they actually get activated? I built a four-page Power BI report to answer both questions using 10,000 synthetic merchant applications.

[Download the Power BI report](https://github.com/Atharva-Parkar/merchant-onboarding-analytics/raw/refs/heads/main/powerbi/merchant-onboarding.pbix) · [Read the analysis](docs/insights.md) · [View the SQL](sql/02_analysis_queries.sql)

![Summary of the synthetic data. Activation was 92.27% and 98.19% of decisions met the deadline. E-commerce had the highest failure rate.](docs/overview.svg)

## What I found

**726 of the 772 failed applications still met the deadline.** That explains how the team in this simulation could meet its service level agreement (SLA) 98.19% of the time while activating 92.27% of completed applications.

I’d investigate two groups first.

- **E-commerce integrations.** E-commerce applications failed at 11.41%, compared with 6.69% for the other merchant types combined. API errors accounted for 3.85 percentage points of that 4.72-point gap.
- **Weekend submissions in the West.** This group represented 7.44% of applications assessed against the SLA and 30.94% of missed deadlines. In the West, the weekend breach rate was 7.54% versus 2.24% on weekdays.

The [Python generator](data/generate_data.py) deliberately varies failure probabilities and processing times. These figures describe the simulation. No employer or customer records were used.

## Explore the report

Open the [PBIX](powerbi/merchant-onboarding.pbix) in Power BI Desktop. The data is already loaded. To refresh it from the [CSV](data/merchant_applications_raw.csv), change the `FilePath` parameter first. See the [setup guide](docs/build_guide.md).

| Page | What to try |
| --- | --- |
| Executive Summary | Compare activation with the 93% example target. December ends on the 22nd, so the volume comparison uses the first 22 days of each month. |
| Failure Analysis | Choose E-commerce, then right-click the API error bar and drill through to Application Details. |
| SLA and Processing Time | Compare weekend and weekday cells in the West row. Hover over a region for decision counts and the 90th percentile activation time. |
| Application Details | Inspect the 108 failed e-commerce applications with an API error, or open the page directly and filter to the eight pending applications. |

The report includes 40 DAX measures, including the weekday calculations and dynamic summaries. The [setup guide](docs/build_guide.md) explains how to change targets, interpret the comparisons and reproduce a drill-through.

## Reproduce the numbers

From the repository root, run the following with Python 3 and SQLite 3.38 or newer. The script uses Python’s standard library and an in-memory database.

```sh
python sql/run.py
```

The [runner](sql/run.py) loads 10,150 raw rows, runs the [cleaning and modeling SQL](sql/01_clean_and_model.sql), checks the results against the report and prints the analysis tables. The [Power Query steps](powerbi/power_query.m) and [DAX measures](powerbi/measures.dax) are also available as plain text.
