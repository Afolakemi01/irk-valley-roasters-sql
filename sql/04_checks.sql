-- Check 1: No gaps and no overlaps between versions of the same café
-- Check 1: No gaps and no overlaps between versions of the same café

WITH versions AS (
    SELECT
        cafe_code,
        valid_from,
        valid_to,
        LEAD(valid_from) OVER (
            PARTITION BY cafe_code
            ORDER BY valid_from
        ) AS next_from
    FROM warehouse.dim_cafe
)
SELECT *
FROM versions
WHERE next_from IS NOT NULL
  AND valid_to <> next_from;

-- Result: 0 rows = PASS. A returned row means valid_to <> next_from:
-- valid_to < next_from is a gap (days with no version),
-- valid_to > next_from is an overlap (two versions cover the same days).

-- Check 2: Exactly one current row per cafe_code
-- GROUP BY cafe_code only, so every current row for the same café lands in one group.
SELECT cafe_code,
       COUNT(*) AS current_rows
FROM warehouse.dim_cafe
WHERE is_current = TRUE
GROUP BY cafe_code
HAVING COUNT(*) > 1
ORDER BY cafe_code;
-- Result: 0 rows = PASS. A returned row means a café has more than one current row
-- (the close step failed), which would make the fact load match two versions and double revenue.

-- Check 2b: every café has a current row
SELECT COUNT(DISTINCT cafe_code)                     AS cafes,
       COUNT(*) FILTER (WHERE is_current = TRUE)     AS current_rows,
       CASE WHEN COUNT(DISTINCT cafe_code) = COUNT(*) FILTER (WHERE is_current = TRUE)
            THEN 'PASS' ELSE 'FAIL' END              AS status
FROM warehouse.dim_cafe;
-- Result: 5 cafés, 5 current rows, PASS.

-- Check 3: Type 0 held: C04's opened_date is still the first value it was loaded with
SELECT 'staging.cafe_snapshot' AS tbl,
    opened_date
FROM  staging.cafe_snapshot
WHERE snapshot_date = DATE '2026-03-01'
AND UPPER(TRIM(cafe_code)) = 'C04'

UNION ALL

SELECT 'warehouse.dim_cafe',
    date_opened
FROM warehouse.dim_cafe
WHERE cafe_code = 'C04';
-- Result: Result: The query returned two records, and both show C04's opening date as 20
-- August 2024. This confirms that the Type 0 attribute (date_opened) was preserved and
-- not overwritten when the staging data later showed a different date.

-- Check 4: Reconciliation of staging vs fact
WITH staging_record AS (
    SELECT COUNT(*) AS source_row_count,
        SUM(bags * price_per_bag) AS source_revenue
    FROM staging.order_export
),
fact_record AS (
    SELECT COUNT(*) AS fact_row_count,
    SUM(quantity * price_per_bag) AS fact_revenue
    FROM warehouse.fact_order_line
)
SELECT sr.source_row_count AS source_row_count,
    sr.source_revenue AS source_revenue,
    fr.fact_row_count AS fact_row_count,
    fr.fact_revenue AS fact_revenue,
   CASE
    WHEN sr.source_row_count = fr.fact_row_count
    AND
    sr.source_revenue =  fr.fact_revenue
    THEN 'PASS'
    ELSE 'FAIL'
    END AS status
FROM staging_record sr
CROSS JOIN fact_record fr;
-- Result: The reconciliation returned PASS. Both staging and fact tables contain
-- 11 records, and their total revenue matches at £344.50. This confirms that
-- all 11 source rows have been loaded into the fact table without any discrepancy in
-- the total revenue.
