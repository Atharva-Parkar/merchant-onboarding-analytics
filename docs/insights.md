# Where I’d investigate first

The sample covers July 1 through December 22, 2026. I used the submission date for every comparison, including applications that finished the next day.

## A fast decision can still be a failure

| Outcome | Within 24 hours | Over 24 hours | Still open | Total |
| --- | ---: | ---: | ---: | ---: |
| Activated | 9,085 | 135 | 0 | 9,220 |
| Failed | 726 | 46 | 0 | 772 |
| Pending | 0 | 0 | 8 | 8 |
| Total | 9,811 | 181 | 8 | 10,000 |

Of the 181 applications that missed the deadline, 135 eventually activated. Looking only at failed applications would miss most delays. I’d keep activation and response time side by side when reviewing the queue.

## Why e-commerce stands out

Validation was the most frequent failure reason overall, with 211 cases. Within e-commerce, API errors led with 108 of 250 failures. I divided each reason count by **all completed applications in that segment** to see how much it contributed to the difference.

| Segment | Completed | Failures | API errors | API failure rate | Other failure rate | Total failure rate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| E-commerce | 2,191 | 250 | 108 | 4.93% | 6.48% | 11.41% |
| Other types combined | 7,801 | 522 | 84 | 1.08% | 5.61% | 6.69% |

The API component differs by 3.85 percentage points. Across all other reasons combined, the difference is 0.87 points. I’d request endpoint names, response codes and retry histories to see whether the errors cluster around one integration. The sample only records the final failure reason.

Retail needs a different check. Missing data accounted for 90 of 221 retail failures. I’d look for fields that repeatedly arrive empty before adding validation rules.

## Where deadlines slip

Weekend submissions accounted for 115 breaches and the West accounted for 100. Those groups overlap. Grouping by both region and submission day gives the following breakdown.

| West submissions | Assessed | Missed deadline | Breach rate |
| --- | ---: | ---: | ---: |
| Weekday | 1,961 | 44 | 2.24% |
| Weekend | 743 | 56 | 7.54% |

The 56 weekend breaches in the West represent 30.94% of all 181 breaches. I’d compare time waiting for assignment with time spent processing each application. The two timestamps available here only measure total elapsed time, so they cannot establish whether staffing or processing caused the delay.

The [generator](../data/generate_data.py) increases simulated processing time on weekends and in the West. It also changes the mix of failure reasons by merchant type. The [analysis queries](../sql/02_analysis_queries.sql) show how to identify these patterns in the resulting records.
