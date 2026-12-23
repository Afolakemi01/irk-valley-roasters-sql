DROP SCHEMA IF EXISTS warehouse CASCADE;
CREATE SCHEMA warehouse;

CREATE TABLE warehouse.dim_cafe (
    cafe_key INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cafe_code TEXT NOT NULL,
    cafe_name TEXT NOT NULL,
    owner_name TEXT NOT NULL,
    sales_region TEXT NOT NULL CHECK (sales_region IN ('North', 'South', 'East')),
    current_region TEXT CHECK (current_region IN ('North', 'South', 'East')),
    date_opened DATE NOT NULL,
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL DEFAULT DATE '9999-12-31',
    is_current BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE warehouse.dim_product (
    product_key INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_code TEXT NOT NULL UNIQUE,
    product_name TEXT NOT NULL,
    roast_level TEXT NOT NULL
);

CREATE TABLE warehouse.fact_order_line (
    order_no INTEGER NOT NULL,
    product_key INTEGER NOT NULL,
    cafe_key INTEGER NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    price_per_bag NUMERIC(10,2) NOT NULL CHECK (price_per_bag > 0),
    order_date DATE NOT NULL,

    CONSTRAINT pk_fact_order_line
        PRIMARY KEY (order_no, product_key),

    CONSTRAINT fk_fact_order_line_product
        FOREIGN KEY (product_key)
        REFERENCES warehouse.dim_product(product_key),

    CONSTRAINT fk_fact_order_line_cafe
        FOREIGN KEY (cafe_key)
        REFERENCES warehouse.dim_cafe(cafe_key)
);

