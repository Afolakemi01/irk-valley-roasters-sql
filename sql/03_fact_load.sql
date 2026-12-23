-- Load dim_product:
-- Checking for messy records:
SELECT DISTINCT
    product_code,
    product_name,
    roast_level
FROM staging.order_export;
-- Result: 4 distinct product codes were returned. However, col-03 and COL-03 differ only in letter case, so they represent a potential duplicate after standardisation. The product code will be normalised to uppercase before loading.

-- Loading warehouse.dim_product:
BEGIN;

INSERT INTO warehouse.dim_product (product_code, product_name, roast_level)
SELECT DISTINCT
    UPPER(TRIM(product_code)),
    INITCAP(TRIM(product_name)),
    INITCAP(TRIM(roast_level))
FROM staging.order_export
ON CONFLICT (product_code) DO NOTHING;

COMMIT;

-- Loading the fact table:
BEGIN;
INSERT INTO warehouse.fact_order_line (order_no, product_key, cafe_key, quantity, price_per_bag, order_date)
SELECT se.order_no,
    dp.product_key,
    dc.cafe_key,
    se.bags,
    se.price_per_bag,
    se.order_date
FROM staging.order_export se
JOIN warehouse.dim_product dp
    ON UPPER(TRIM(se.product_code)) = dp.product_code

JOIN warehouse.dim_cafe dc
    ON UPPER(TRIM(se.cafe_code)) = dc.cafe_code

WHERE se.order_date >= dc.valid_from
    AND se.order_date < dc.valid_to;

-- Reconciliation check:
SELECT (SELECT COUNT(DISTINCT order_no)
        FROM staging.order_export AS source_count),

    (SELECT COUNT(DISTINCT order_no)
    FROM warehouse.fact_order_line AS fact_count);

COMMIT;

SELECT *
FROM warehouse.fact_order_line
ORDER BY order_no;

-- Change-day check: which C02 version did order 1005 (2 March, the move day) land on?
SELECT f.order_no,
       f.order_date,
       d.cafe_key,
       d.sales_region,
       d.valid_from,
       d.valid_to,
       d.is_current
FROM warehouse.fact_order_line AS f
JOIN warehouse.dim_cafe AS d
  ON d.cafe_key = f.cafe_key
WHERE d.cafe_code = 'C02';
-- Result: Order 1005 landed on the new/current version of café C02, with cafe_key = 5 and sales_region = North.
-- Why: The move took effect on 2 March 2026. The new North version has valid_from = 2026-03-02 and valid_to = 9999-12-31. The date condition:
-- order_date >= valid_from
-- AND order_date < valid_to
-- means the order date (2 March) matches the new North version, not the old South version, which ended on 2 March.
-- The old version's date range excludes 2 March because order_date < valid_to is false when both dates are 2 March.
-- Therefore, the order correctly lands on the North version.
