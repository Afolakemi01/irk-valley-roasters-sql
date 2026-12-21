-- 00_setup.sql
-- Irk Valley Roasters: staging data (source extracts).
-- Run once in database irk_valley:  psql -d irk_valley -f sql/00_setup.sql
-- Re-runnable: drops and rebuilds the staging schema.

BEGIN;

DROP SCHEMA IF EXISTS staging CASCADE;
CREATE SCHEMA staging;

-- 1) Order export from the sales system: one row per order line, flat and repetitive.
CREATE TABLE staging.order_export (
    order_no       INTEGER,
    order_date     DATE,
    cafe_code      TEXT,
    cafe_name      TEXT,
    product_code   TEXT,
    product_name   TEXT,
    roast_level    TEXT,
    bags           INTEGER,
    price_per_bag  NUMERIC(6,2)
);

INSERT INTO staging.order_export
    (order_no, order_date, cafe_code, cafe_name, product_code, product_name, roast_level, bags, price_per_bag)
VALUES
    (1001, '2026-03-01', 'C01', 'Bean There',  'ETH-01',  'Ethiopia Yirgacheffe', 'Light',  4, 12.50),
    (1001, '2026-03-01', 'C01', 'Bean There',  'BRZ-02',  'Brazil Santos',        'Medium', 2, 10.00),
    (1002, '2026-03-01', 'C02', 'Grind House', 'ETH-01',  'Ethiopia Yirgacheffe', 'Light',  3, 12.50),
    (1003, '2026-03-01', 'C03', 'Daily Cup',   'COL-03',  'Colombia Huila',       'Dark',   5, 11.00),
    (1004, '2026-03-01', 'C04', 'Steam Room',  'BRZ-02',  'Brazil Santos',        'Medium', 2, 10.00),
    (1005, '2026-03-02', 'C02', 'Grind House', 'BRZ-02',  'Brazil Santos',        'Medium', 6, 10.00),
    (1006, '2026-03-02', 'C01', 'Bean There',  ' col-03', 'Colombia Huila',       'Dark',   1, 11.00),
    (1007, '2026-03-03', 'C05', 'Brew Lab',    'ETH-01',  'Ethiopia Yirgacheffe', 'Light',  2, 13.00),
    (1008, '2026-03-03', 'C02', 'Grind House', 'ETH-01',  'Ethiopia Yirgacheffe', 'Light',  1, 13.00),
    (1008, '2026-03-03', 'C02', 'Grind House', 'COL-03',  'Colombia Huila',       'Dark',   2, 11.00),
    (1009, '2026-03-03', 'C03', 'Daily Cup',   'BRZ-02',  'Brazil Santos',        'Medium', 3, 10.00);

-- 2) Nightly café snapshot from the CRM: the full café list as it stood on each night.
CREATE TABLE staging.cafe_snapshot (
    snapshot_date  DATE,
    cafe_code      TEXT,
    cafe_name      TEXT,
    owner_name     TEXT,
    sales_region   TEXT,
    opened_date    DATE
);

INSERT INTO staging.cafe_snapshot
    (snapshot_date, cafe_code, cafe_name, owner_name, sales_region, opened_date)
VALUES
    -- Night 1
    ('2026-03-01', 'C01', 'Bean There',  'Asha Patel',  'North', '2024-05-10'),
    ('2026-03-01', 'C02', 'Grind House', 'Tom Reilly',  'South', '2023-11-02'),
    ('2026-03-01', 'C03', 'Daily Cup',   'Mia Hughs',   'North', '2025-01-15'),
    ('2026-03-01', 'C04', 'Steam Room',  'Dev Shah',    'South', '2024-08-20'),
    -- Night 2
    ('2026-03-02', 'C01', 'Bean There',  'Asha Patel',  'North', '2024-05-10'),
    ('2026-03-02', 'C02', 'Grind House', 'Tom Reilly',  'North', '2023-11-02'),
    ('2026-03-02', 'C03', 'Daily Cup',   'Mia Hughes',  'North', '2025-01-15'),
    ('2026-03-02', 'C04', 'Steam Room',  'Dev Shah',    'South', '2024-08-21'),
    -- Night 3
    ('2026-03-03', 'C01', 'Bean There',  'Asha Patel',  'North', '2024-05-10'),
    ('2026-03-03', 'C02', 'Grind House', 'Tom Reilly',  'North', '2023-11-02'),
    ('2026-03-03', 'C03', 'Daily Cup',   'Mia Hughes',  'North', '2025-01-15'),
    ('2026-03-03', 'C04', 'Steam Room',  'Dev Shah',    'South', '2024-08-21'),
    ('2026-03-03', 'C05', 'Brew Lab',    'Sam Okafor',  'East',  '2026-03-03');

COMMIT;
