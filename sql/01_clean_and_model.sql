-- SQLite. Run python sql/run.py from the project root to load raw_applications.
-- One row per application. Remove identical rows and reject conflicting IDs.
DROP VIEW IF EXISTS clean_applications;
CREATE VIEW clean_applications AS
SELECT DISTINCT
    TRIM(application_id) AS application_id,
    TRIM(merchant_id)    AS merchant_id,
    TRIM(merchant_name)  AS merchant_name,
    CASE LOWER(TRIM(merchant_type))
        WHEN 'retail' THEN 'Retail' WHEN 'restaurant' THEN 'Restaurant'
        WHEN 'e-commerce' THEN 'E-commerce' WHEN 'services' THEN 'Services'
        ELSE 'Unknown' END AS merchant_type,
    COALESCE(NULLIF(TRIM(region), ''), 'Unknown') AS region,
    TRIM(submitted_at) AS submitted_at,
    NULLIF(TRIM(completed_at), '') AS completed_at,
    TRIM(status) AS status,
    NULLIF(TRIM(failure_reason), '') AS failure_reason
FROM raw_applications;

DROP VIEW IF EXISTS application_metrics;
DROP TABLE IF EXISTS fact_application;
DROP TABLE IF EXISTS dim_region;
DROP TABLE IF EXISTS dim_merchant_type;
CREATE TABLE dim_region (region_key INTEGER PRIMARY KEY, region TEXT UNIQUE);
INSERT INTO dim_region (region) SELECT DISTINCT region FROM clean_applications ORDER BY 1;
CREATE TABLE dim_merchant_type (type_key INTEGER PRIMARY KEY, merchant_type TEXT UNIQUE);
INSERT INTO dim_merchant_type (merchant_type) SELECT DISTINCT merchant_type FROM clean_applications ORDER BY 1;

CREATE TABLE fact_application AS
SELECT c.application_id, c.merchant_id, c.merchant_name,
       DATE(c.submitted_at) AS submitted_date, c.submitted_at, c.completed_at,
       r.region_key, t.type_key, c.status, c.failure_reason,
       (unixepoch(c.completed_at) - unixepoch(c.submitted_at)) / 3600.0 AS processing_hours
FROM clean_applications c
JOIN dim_region r ON r.region = c.region
JOIN dim_merchant_type t ON t.merchant_type = c.merchant_type;

CREATE UNIQUE INDEX application_id_idx ON fact_application(application_id);

-- Match the snapshot and 24-hour clock in the report's SLA Result column.
CREATE VIEW application_metrics AS
SELECT f.*, r.region, t.merchant_type,
       CASE WHEN strftime('%w', submitted_date) IN ('0', '6')
            THEN 'Weekend' ELSE 'Weekday' END AS day_type,
       CASE WHEN processing_hours <= 24 THEN 'Met'
            WHEN completed_at IS NOT NULL THEN 'Breached'
            WHEN unixepoch('2026-12-23') - unixepoch(submitted_at) > 86400 THEN 'Breached'
            ELSE 'Open' END AS sla_result
FROM fact_application f
JOIN dim_region r USING (region_key)
JOIN dim_merchant_type t USING (type_key);
