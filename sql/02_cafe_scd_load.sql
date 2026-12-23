-- 02_cafe_scd_load.sql
-- Nightly load of warehouse.dim_cafe from staging.cafe_snapshot.
-- The SAME four steps run every night; only the snapshot date changes.
--   Step 1  Type 2 close   : old version gets valid_to = tonight, is_current = FALSE
--   Step 2  Type 2 insert  : new version (or new café) with valid_from = tonight, valid_to = 9999-12-31
--                            date_opened is Type 0: a café that already exists keeps its first value
--   Step 3  Type 1         : cafe_name and owner_name overwritten on ALL versions
--   Step 4  Type 6 (last)  : current_region set on ALL versions to tonight's region
-- Each night runs inside BEGIN ... COMMIT, so a failure leaves the dimension unchanged.

-- ===================================================================
-- Night 1: first load. 4 new cafés (C01–C04). Expected dimension rows: 4.
-- ===================================================================
BEGIN;
-- Step 1 (Type 2): close the current version of any café whose region changed
UPDATE warehouse.dim_cafe AS dc
SET valid_to   = cs.snapshot_date,
    is_current = FALSE
FROM staging.cafe_snapshot AS cs
WHERE cs.snapshot_date = DATE '2026-03-01'
  AND dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND dc.is_current = TRUE
  AND dc.sales_region IS DISTINCT FROM INITCAP(TRIM(cs.sales_region));

-- Step 2 (Type 2 + new members): insert a version for every café with no current row
INSERT INTO warehouse.dim_cafe
    (cafe_code, cafe_name, owner_name, sales_region, current_region, date_opened, valid_from)
SELECT UPPER(TRIM(cs.cafe_code)), INITCAP(TRIM(cs.cafe_name)), INITCAP(TRIM(cs.owner_name)),
       INITCAP(TRIM(cs.sales_region)), INITCAP(TRIM(cs.sales_region)),
       COALESCE((SELECT MIN(old.date_opened) FROM warehouse.dim_cafe AS old
                 WHERE old.cafe_code = UPPER(TRIM(cs.cafe_code))), cs.opened_date),
       cs.snapshot_date
FROM staging.cafe_snapshot AS cs
WHERE cs.snapshot_date = DATE '2026-03-01'
  AND NOT EXISTS (SELECT 1 FROM warehouse.dim_cafe AS dc
                  WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code)) AND dc.is_current = TRUE)
ORDER BY UPPER(TRIM(cs.cafe_code));

-- Step 3 (Type 1): overwrite cafe_name and owner_name on ALL versions
UPDATE warehouse.dim_cafe AS dc
SET cafe_name  = INITCAP(TRIM(cs.cafe_name)),
    owner_name = INITCAP(TRIM(cs.owner_name))
FROM staging.cafe_snapshot AS cs
WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND cs.snapshot_date = DATE '2026-03-01'
  AND (dc.cafe_name  IS DISTINCT FROM INITCAP(TRIM(cs.cafe_name))
    OR dc.owner_name IS DISTINCT FROM INITCAP(TRIM(cs.owner_name)));

-- Step 4 (Type 6, last): every version carries the café's current region
UPDATE warehouse.dim_cafe AS dc
SET current_region = INITCAP(TRIM(cs.sales_region))
FROM staging.cafe_snapshot AS cs
WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND cs.snapshot_date = DATE '2026-03-01';
COMMIT;

-- Row-count check after 2026-03-01
SELECT COUNT(*) AS dim_cafe_rows FROM warehouse.dim_cafe;

-- ===================================================================
-- Night 2: C02 moves South -> North (Type 2), C03 owner corrected (Type 1),
-- C04 opened_date differs in the CRM (Type 0, ignored). Expected dimension rows: 5.
-- ===================================================================
BEGIN;
-- Step 1 (Type 2): close the current version of any café whose region changed
UPDATE warehouse.dim_cafe AS dc
SET valid_to   = cs.snapshot_date,
    is_current = FALSE
FROM staging.cafe_snapshot AS cs
WHERE cs.snapshot_date = DATE '2026-03-02'
  AND dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND dc.is_current = TRUE
  AND dc.sales_region IS DISTINCT FROM INITCAP(TRIM(cs.sales_region));

-- Step 2 (Type 2 + new members): insert a version for every café with no current row
INSERT INTO warehouse.dim_cafe
    (cafe_code, cafe_name, owner_name, sales_region, current_region, date_opened, valid_from)
SELECT UPPER(TRIM(cs.cafe_code)), INITCAP(TRIM(cs.cafe_name)), INITCAP(TRIM(cs.owner_name)),
       INITCAP(TRIM(cs.sales_region)), INITCAP(TRIM(cs.sales_region)),
       COALESCE((SELECT MIN(old.date_opened) FROM warehouse.dim_cafe AS old
                 WHERE old.cafe_code = UPPER(TRIM(cs.cafe_code))), cs.opened_date),
       cs.snapshot_date
FROM staging.cafe_snapshot AS cs
WHERE cs.snapshot_date = DATE '2026-03-02'
  AND NOT EXISTS (SELECT 1 FROM warehouse.dim_cafe AS dc
                  WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code)) AND dc.is_current = TRUE)
ORDER BY UPPER(TRIM(cs.cafe_code));

-- Step 3 (Type 1): overwrite cafe_name and owner_name on ALL versions
UPDATE warehouse.dim_cafe AS dc
SET cafe_name  = INITCAP(TRIM(cs.cafe_name)),
    owner_name = INITCAP(TRIM(cs.owner_name))
FROM staging.cafe_snapshot AS cs
WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND cs.snapshot_date = DATE '2026-03-02'
  AND (dc.cafe_name  IS DISTINCT FROM INITCAP(TRIM(cs.cafe_name))
    OR dc.owner_name IS DISTINCT FROM INITCAP(TRIM(cs.owner_name)));

-- Step 4 (Type 6, last): every version carries the café's current region
UPDATE warehouse.dim_cafe AS dc
SET current_region = INITCAP(TRIM(cs.sales_region))
FROM staging.cafe_snapshot AS cs
WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND cs.snapshot_date = DATE '2026-03-02';
COMMIT;

-- Row-count check after 2026-03-02
SELECT COUNT(*) AS dim_cafe_rows FROM warehouse.dim_cafe;

-- ===================================================================
-- Night 3: no changes to existing cafés; C05 is a new member (East). Expected dimension rows: 6.
-- ===================================================================
BEGIN;
-- Step 1 (Type 2): close the current version of any café whose region changed
UPDATE warehouse.dim_cafe AS dc
SET valid_to   = cs.snapshot_date,
    is_current = FALSE
FROM staging.cafe_snapshot AS cs
WHERE cs.snapshot_date = DATE '2026-03-03'
  AND dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND dc.is_current = TRUE
  AND dc.sales_region IS DISTINCT FROM INITCAP(TRIM(cs.sales_region));

-- Step 2 (Type 2 + new members): insert a version for every café with no current row
INSERT INTO warehouse.dim_cafe
    (cafe_code, cafe_name, owner_name, sales_region, current_region, date_opened, valid_from)
SELECT UPPER(TRIM(cs.cafe_code)), INITCAP(TRIM(cs.cafe_name)), INITCAP(TRIM(cs.owner_name)),
       INITCAP(TRIM(cs.sales_region)), INITCAP(TRIM(cs.sales_region)),
       COALESCE((SELECT MIN(old.date_opened) FROM warehouse.dim_cafe AS old
                 WHERE old.cafe_code = UPPER(TRIM(cs.cafe_code))), cs.opened_date),
       cs.snapshot_date
FROM staging.cafe_snapshot AS cs
WHERE cs.snapshot_date = DATE '2026-03-03'
  AND NOT EXISTS (SELECT 1 FROM warehouse.dim_cafe AS dc
                  WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code)) AND dc.is_current = TRUE)
ORDER BY UPPER(TRIM(cs.cafe_code));

-- Step 3 (Type 1): overwrite cafe_name and owner_name on ALL versions
UPDATE warehouse.dim_cafe AS dc
SET cafe_name  = INITCAP(TRIM(cs.cafe_name)),
    owner_name = INITCAP(TRIM(cs.owner_name))
FROM staging.cafe_snapshot AS cs
WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND cs.snapshot_date = DATE '2026-03-03'
  AND (dc.cafe_name  IS DISTINCT FROM INITCAP(TRIM(cs.cafe_name))
    OR dc.owner_name IS DISTINCT FROM INITCAP(TRIM(cs.owner_name)));

-- Step 4 (Type 6, last): every version carries the café's current region
UPDATE warehouse.dim_cafe AS dc
SET current_region = INITCAP(TRIM(cs.sales_region))
FROM staging.cafe_snapshot AS cs
WHERE dc.cafe_code = UPPER(TRIM(cs.cafe_code))
  AND cs.snapshot_date = DATE '2026-03-03';
COMMIT;

-- Row-count check after 2026-03-03
SELECT COUNT(*) AS dim_cafe_rows FROM warehouse.dim_cafe;

-- Final state
SELECT * FROM warehouse.dim_cafe ORDER BY cafe_code, valid_from;
