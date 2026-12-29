-- Headline metrics. An application can fail and still meet the response deadline.
SELECT COUNT(*) AS applications,
       SUM(status='Activated') AS activated,
       SUM(status='Failed') AS failed,
       SUM(status='Pending') AS pending,
       ROUND(100.0 * SUM(status='Activated') / SUM(status<>'Pending'), 2) AS activation_pct,
       ROUND(AVG(CASE WHEN status='Activated' THEN processing_hours END), 2) AS avg_activation_hours,
       SUM(sla_result='Met') AS met,
       SUM(sla_result='Breached') AS breaches,
       ROUND(100.0 * SUM(sla_result='Met') / SUM(sla_result<>'Open'), 2) AS sla_pct
FROM application_metrics;

-- Failure rates use completed applications. Reason counts use failures only.
SELECT merchant_type, SUM(status<>'Pending') AS completed, SUM(status='Failed') AS failed,
       ROUND(100.0 * SUM(status='Failed') / SUM(status<>'Pending'), 2) AS failure_pct,
       SUM(CASE WHEN failure_reason='API error' THEN 1 ELSE 0 END) AS api_errors,
       SUM(CASE WHEN failure_reason='Missing data' THEN 1 ELSE 0 END) AS missing_data
FROM application_metrics GROUP BY merchant_type ORDER BY failure_pct DESC;

-- Which failures would an integration check actually address?
SELECT failure_reason, COUNT(*) AS failures,
       SUM(merchant_type='E-commerce') AS ecommerce, SUM(merchant_type='Retail') AS retail,
       SUM(merchant_type='Restaurant') AS restaurant, SUM(merchant_type='Services') AS services
FROM application_metrics WHERE status='Failed'
GROUP BY failure_reason ORDER BY failures DESC;

-- How often does a quick response still end in failure?
SELECT status, COUNT(*) AS applications, SUM(sla_result='Met') AS met,
       SUM(sla_result='Breached') AS breaches, SUM(sla_result='Open') AS open
FROM application_metrics GROUP BY status;

-- Region and submission day are two overlapping ways to group the same applications.
SELECT region, SUM(sla_result<>'Open') AS assessed, SUM(sla_result='Breached') AS breaches,
       ROUND(100.0 * SUM(sla_result='Met') / SUM(sla_result<>'Open'), 2) AS sla_pct
FROM application_metrics GROUP BY region ORDER BY breaches DESC;

SELECT day_type, SUM(sla_result<>'Open') AS assessed, SUM(sla_result='Breached') AS breaches,
       ROUND(AVG(CASE WHEN status='Activated' THEN processing_hours END), 2) AS avg_activation_hours,
       ROUND(100.0 * SUM(sla_result='Met') / SUM(sla_result<>'Open'), 2) AS sla_pct
FROM application_metrics GROUP BY day_type;

-- Find the intersection and measure its contribution to all missed deadlines.
SELECT region, day_type, SUM(sla_result<>'Open') AS assessed,
       SUM(sla_result='Breached') AS breaches,
       ROUND(100.0 * SUM(sla_result='Breached') / SUM(sla_result<>'Open'), 2) AS breach_pct,
       ROUND(100.0 * SUM(sla_result='Breached') / SUM(SUM(sla_result='Breached')) OVER (), 2)
           AS share_of_breaches_pct
FROM application_metrics GROUP BY region, day_type ORDER BY breaches DESC;

-- Group by submission date. December ends on the 22nd.
SELECT substr(submitted_date,1,7) AS month, COUNT(*) AS applications,
       SUM(status='Activated') AS activations, COUNT(DISTINCT submitted_date) AS days_observed
FROM application_metrics GROUP BY month ORDER BY month;

-- Split the failure rate into API and non-API components using the same denominator.
SELECT CASE WHEN merchant_type='E-commerce' THEN 'E-commerce' ELSE 'All others' END AS segment,
       COUNT(*) AS completed, SUM(status='Failed') AS failures,
       SUM(CASE WHEN failure_reason='API error' THEN 1 ELSE 0 END) AS api_errors,
       ROUND(100.0 * SUM(status='Failed') / COUNT(*), 2) AS failure_pct,
       ROUND(100.0 * SUM(CASE WHEN failure_reason='API error' THEN 1 ELSE 0 END)
             / COUNT(*), 2) AS api_failure_pct,
       ROUND(100.0 * SUM(CASE WHEN status='Failed' AND failure_reason<>'API error' THEN 1 ELSE 0 END)
             / COUNT(*), 2) AS other_failure_pct
FROM application_metrics WHERE status<>'Pending' GROUP BY 1 ORDER BY 1 DESC;

-- Compare the same number of days in November and December.
SELECT substr(submitted_date, 1, 7) AS month, COUNT(*) AS submissions,
       ROUND(AVG(CASE WHEN status='Activated' THEN processing_hours END), 2) AS activation_hours
FROM application_metrics
WHERE submitted_date BETWEEN '2026-11-01' AND '2026-12-22'
  AND substr(submitted_date, 9, 2) <= '22'
GROUP BY month ORDER BY month;

-- Match the heatmap. Monday is day 1, Sunday is day 7.
SELECT region, (CAST(strftime('%w', submitted_date) AS INTEGER) + 6) % 7 + 1 AS weekday,
       SUM(sla_result <> 'Open') AS assessed, SUM(sla_result = 'Breached') AS late,
       ROUND(100.0 * SUM(sla_result = 'Breached') / SUM(sla_result <> 'Open'), 2) AS breach_pct
FROM application_metrics
GROUP BY region, weekday ORDER BY region, weekday;

-- Reconcile the example drill-through and pending age.
SELECT SUM(merchant_type='E-commerce' AND failure_reason='API error') AS api_drillthrough_rows,
       ROUND(MAX(CASE WHEN status='Pending' THEN
           (unixepoch('2026-12-23') - unixepoch(submitted_at)) / 3600.0 END), 2) AS oldest_pending_hours,
       ROUND(100.0 * SUM(status='Activated' AND submitted_date >= '2026-11-23')
             / SUM(status<>'Pending' AND submitted_date >= '2026-11-23'), 2) AS trailing_activation_pct
FROM application_metrics;
