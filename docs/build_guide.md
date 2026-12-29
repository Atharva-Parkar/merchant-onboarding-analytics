# Open, refresh and check the report

## View the saved report

Download [merchant-onboarding.pbix](../powerbi/merchant-onboarding.pbix) and open it in Power BI Desktop. Start on **Executive Summary**. The saved model contains all 10,000 applications.

The navigation buttons across the top link the four pages. In Desktop edit mode, use Ctrl+click to follow a button action. **Reset filters** clears slicers. The date, region and merchant type slicers are shared across the first three pages. The status and failure reason slicers live on **Application Details**, so selecting Failed there leaves the overview rates intact.

### Trace an API error

1. Open **Failure Analysis** and select **E-commerce** in the merchant type slicer.
2. The leading reason should change to **API error**, with 108 of 250 failures. Hover over the bar to see the breakdown. The Pareto line accumulates failure share in descending order. Tied counts share a rank and a cumulative percentage.
3. Right-click the API error bar and choose **Drill through → Application Details**, or select it and use **View selected failures**. The detail table should contain 108 application IDs.
4. **Go back** returns to the chart. Reset the slicers before trying a different segment. To review pending work, open the detail page directly and set Status to Pending. If a drill-through filter is still present, clear it in the Filters pane.

### Read the comparisons

- **Activation and SLA gaps** are measured in percentage points. The illustrative targets are 93% activation and 99% SLA compliance. Change the `Activation Target` and `SLA Target` measures and the explanatory note on the summary page together. Green borders mark a favorable comparison. A drop in activation time is favorable.
- **Volume and time changes** use the latest selected month through the last selected day, capped at December 22. The previous month ends on the equivalent day or its last day if shorter. These comparisons start on the first of each month even when a date selection starts later. July has no prior month in the sample.
- **Rolling activation** uses the 30 calendar days ending on the same cutoff. It stays blank until there is a full window. A dash can also mean that there were no eligible applications.
- **Processing hours** end at the decision. For an open application the detail page instead shows age at the snapshot. P90 uses the inclusive 90th percentile of successful activations.
- **Heatmap cells** show the share that missed the deadline for each region and submission weekday. Colors change at 1%, 3% and 6%. Empty cells have no assessed applications.
- **Full sample** notes are fixed reference points. The overview and leading failure summaries recalculate with the selection.

## Refresh from a local copy

1. Download the repository and extract it if needed. The [raw CSV](../data/merchant_applications_raw.csv) is included. The report uses `C:\Data\merchant_applications_raw.csv` as a placeholder.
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
| P90 activation time | 10.75 hours | Activated applications only |
| Oldest pending application | 19.26 hours | Age at the snapshot |
| December 1–22 vs November 1–22 | −5.53% | 1,246 vs 1,319 submissions |
| Rolling activation rate | 92.48% | November 23 through December 22 |
| SLA compliance | 98.19% | 9,811 / (9,811 met + 181 breached) |

The SLA clock runs continuously, including weekends. A decision at exactly 24 hours meets the deadline. An unfinished application older than 24 hours counts as a breach. At midnight on December 23, 2026, all eight pending applications were still within the deadline, so they were excluded from the SLA denominator.

The date table extends to December 31, but submissions stop on December 22. If you change the reporting period, update the generator dates, DAX calendar, snapshot and comparison cutoffs in DAX and SQL, and the sample checks in the runner.


## Validation and earlier version

The saved report definitions passed the Power BI report authoring CLI validator. The data and relationships matched the [original three-page PBIX](https://github.com/Atharva-Parkar/merchant-onboarding-analytics/blob/b3f61ed4e6a12c61e475865ef6500528f2b7e58d/powerbi/merchant-onboarding.pbix). The calculations were checked with an independent DAX evaluator against the sample. Desktop rendering and click behavior still need a Windows smoke test.
