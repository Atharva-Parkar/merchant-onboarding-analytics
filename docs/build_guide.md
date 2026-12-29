# Open, refresh and check the report

## View the saved report

Download [merchant-onboarding.pbix](../powerbi/merchant-onboarding.pbix) and open it in Power BI Desktop. The saved report opens on **SLA and Processing Time**. Select **Executive Summary** for the overview.

Clear the slicers on the page you’re reviewing before comparing totals. Selecting a single status changes the denominator of the rate measures. The written observations on the overview describe the full sample and remain fixed when you filter.

## Refresh from a local copy

1. Download the repository and extract it if needed. The [raw CSV](../data/merchant_applications_raw.csv) is included.
2. In Power BI Desktop, choose **Home → Transform data → Edit parameters**. Set `FilePath` to the full local path of the CSV, including the filename. You can also edit it under **Manage Parameters** in Power Query Editor.
3. Apply the change and refresh. Compare the cards with the figures below.

To recreate the CSV separately, run `python data/generate_data.py` from the repository root. This overwrites the sample CSV with the seeded simulation. Running `python sql/run.py` only reads the CSV.

## Model

[Power Query](../powerbi/power_query.m) trims whitespace, standardizes merchant types, labels blank regions as Unknown and removes duplicate rows. The 10,150 input rows include 150 duplicates. After cleaning, 120 applications have an unknown region.

Each row of `FactApplication` represents one application. The dimension tables filter the fact table through single-direction, one-to-many relationships.

| Dimension | Fact column |
| --- | --- |
| `DimDate[Date]` | `FactApplication[submitted_date]` |
| `DimRegion[region]` | `FactApplication[region]` |
| `DimMerchantType[merchant_type]` | `FactApplication[merchant_type]` |

To rebuild the model, define the text parameter first, then create the three queries from the M file. Add the date table, calculated columns and measures from [measures.dax](../powerbi/measures.dax) individually. Sort Month by Month Number. Format the three rate measures as percentages with two decimal places. The parallel SQLite model uses integer keys for region and merchant type.

## Unfiltered checks

| Metric | Result | Calculation |
| --- | ---: | --- |
| Applications | 10,000 | 9,220 activated, 772 failed, 8 pending |
| Activation rate | 92.27% | 9,220 / 9,992 completed |
| Failure rate | 7.73% | 772 / 9,992 completed |
| Mean activation time | 5.11 hours | Activated applications only |
| Median activation time | 3.36 hours | Activated applications only |
| SLA compliance | 98.19% | 9,811 / (9,811 met + 181 breached) |

The SLA clock runs continuously, including weekends. A decision at exactly 24 hours meets the deadline. An unfinished application older than 24 hours counts as a breach. At midnight on December 23, 2026, all eight pending applications were still within the deadline, so they were excluded from the SLA denominator.

The date table extends to December 31, but submissions stop on December 22. If you change the reporting period, update the generator dates, DAX calendar, SLA cutoff in DAX and SQL, and the sample checks in the runner.
