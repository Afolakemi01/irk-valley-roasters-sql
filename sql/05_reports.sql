-- R1: Revenue by region as it was
-- GROUP BY column: sales_region.
-- This uses the historical region stored in each café version,
-- showing revenue according to the region at the time of the order.

SELECT
    dc.sales_region AS sales_region,
    SUM(fl.quantity * fl.price_per_bag) AS revenue_gbp
FROM warehouse.dim_cafe dc
JOIN warehouse.fact_order_line fl
ON dc.cafe_key = fl.cafe_key
GROUP BY dc.sales_region
ORDER BY revenue_gbp DESC, sales_region;

-- R2: Revenue by region as it is today
-- GROUP BY column: current_region.
-- Condition 2: This covers all versions of each café, including historical versions.
-- All historical versions are grouped under the café's latest region.

SELECT
    dc.current_region AS current_region,
    SUM(fl.quantity * fl.price_per_bag) AS revenue_gbp
FROM warehouse.dim_cafe dc
JOIN warehouse.fact_order_line fl
ON dc.cafe_key = fl.cafe_key
GROUP BY dc.current_region
ORDER BY revenue_gbp DESC, current_region;

-- R3: Café C02 only. Show its revenue split by version, with region and valid_from.
SELECT dc.cafe_code,
    dc.cafe_key,
    dc.sales_region,
    dc.valid_from,
    SUM(fl.quantity * fl.price_per_bag) AS revenue_gbp
FROM warehouse.dim_cafe dc
JOIN warehouse.fact_order_line fl
ON fl.cafe_key = dc.cafe_key
WHERE dc.cafe_code = 'C02'
GROUP BY dc.cafe_code,
    dc.cafe_key,
    dc.sales_region,
    dc.valid_from
ORDER BY dc.valid_from;
-- Result: The query returned 2 records for café C02, showing its revenue split across
-- its two historical versions. The old South version (cafe_key = 2), valid from 1
-- March 2026, generated £37.50, while the new North version (cafe_key = 5),
-- valid from 2 March 2026, generated £95.00. This confirms that revenue is correctly
-- attributed to each café version according to its historical region.

-- R4: cafés ranked by total revenue
-- DENSE_RANK gives cafés with equal revenue the same rank without skipping the next rank.
WITH cafe_revenue AS (
    SELECT dc.cafe_code,
        dc.cafe_name,
        SUM(fl.quantity * fl.price_per_bag) AS revenue_gbp
    FROM warehouse.dim_cafe dc
    JOIN warehouse.fact_order_line fl
        ON fl.cafe_key = dc.cafe_key
    GROUP BY dc.cafe_code,
    dc.cafe_name
)
SELECT cafe_code,
    cafe_name,
    revenue_gbp,
    DENSE_RANK() OVER(ORDER BY revenue_gbp DESC) AS revenue_rank
FROM cafe_revenue
ORDER BY revenue_rank, cafe_code;
-- Result: The query ranked the five cafés by total revenue, from highest to lowest.
-- Grind House (C02) ranked first with £132.50, followed by Daily Cup (C03) with £85.00.
-- DENSE_RANK() was used so cafés with equal revenue would receive the same rank,
-- without skipping the next rank.
