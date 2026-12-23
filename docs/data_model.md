## Entities, the attributes of each, the relationships, and the cardinality.
Entities:
- CAFE
- ORDER
- PRODUCT
- ORDER_LINE

Attributes:
CAFE:
- cafe_code
- cafe_name
- owner_name
- sales_region
- date_opened

ORDER:
- order_number
- order_date
- cafe_code

PRODUCT:
- product_code
- product_name
- roast_level


ORDER_LINE:
- order_number
- product_code
- quantity
- price_per_bag

Cardinality:
CAFE:
- One cafe can have zero or many orders (0 to many).
- Each order belongs to exactly one café (1..1).

ORDER:
- One order contains one or many order lines (1..many).
- Each order line belongs to exactly one order (1..1).

PRODUCT:
- One product can appear in zero or many order lines (0..many).
- Each order line refers to exactly one product (1..1).

ORDER_LINE:
- Each order line belongs to exactly one ORDER (1..1).
- Each order line refers to exactly one PRODUCT (1..1).

## Mermaid ER diagram
```mermaid
erDiagram
CAFE ||--o{ ORDER : receives
ORDER ||--|{ ORDER_LINE : contains
PRODUCT ||--o{ ORDER_LINE : "appears in"


CAFE {
    string cafe_code PK
    string cafe_name
    string owner_name
    string sales_region
    date date_opened
}

ORDER {
    integer order_number PK
    date order_date
    string cafe_code FK
}

PRODUCT {
    string product_code PK
    string product_name
    string roast_level
}

ORDER_LINE {
    integer order_number PK,FK
    string product_code PK,FK
    numeric quantity
    numeric price_per_bag
}

```

## Normalisation:
1: The full FD set for order_export, including any composite subject

order_no -> order_date, cafe_code
cafe_code -> cafe_name
product_code -> product_name, roast_level
(order_no, product_code) -> bags, price_per_bag

2: Which normal form order_export is in, and why, naming the exact dependency that breaks the next form?

The order_export table is in First Normal Form (1NF) because each cell contains a single atomic value, and each row represents one order line.

However, it violates Second Normal Form (2NF) because not all non-key attributes depend on the whole composite primary key (order_no, product_code).

For example: order_no → order_date
The order_date depends on order_no alone rather than the entire composite key. This is a partial dependency, which violates 2NF.

Therefore, order_export is in 1NF but not 2NF.

3: The list of 3NF tables. These are written out in the doc only, not built.
Second Normal Form (2NF) -> Third Normal Form (3NF):

To achieve 2NF, every non-key attribute must depend on the whole primary key, not just part of it.

However, order_export has partial dependencies:

order_no → order_date, cafe_code
product_code → product_name, roast_level


These attributes depend on only part of the composite key.
To remove these partial dependencies, we separate the data into the following tables:

ORDER:
Column	    Key
order_no	PK
order_date
cafe_code
cafe_name

PRODUCT:
Column	        Key
product_code	PK
product_name
roast_level

ORDER_LINE:
Column	        Key
order_no	    PK, FK
product_code	PK, FK
bags
price_per_bag

Now, the non-key attributes depend on their respective table keys.

Third Normal Form (3NF):
To achieve 3NF, there must be no transitive dependencies. This means non-key attributes should not depend on other non-key attributes.
order_no → cafe_code → cafe_name is a transitive dependency, so CAFE gets its own table.

Looking at the 2NF tables, cafe_name describes the café, not the order.
We therefore separate café information into its own table.

The final 3NF tables are:

CAFE
- cafe_code (PK)
- cafe_name

ORDER
- order_no (PK)
- order_date
- cafe_code (FK)

PRODUCT
- product_code (PK)
- product_name
- roast_level

ORDER_LINE
- order_no (PK, FK)
- product_code (PK, FK)
- bags
- price_per_bag

## The fact grain, written as what one row stands for:
One row in fact_order_line represents one product within one order.

## Star schema

**Fact grain:** one row in `fact_order_line` represents one product within one order.

| Table | Type | Key | Notes |
|---|---|---|---|
| `warehouse.fact_order_line` | Fact | PK (`order_no`, `product_key`) | Measures: `quantity`, `price_per_bag` (revenue = quantity × price_per_bag). FKs: `cafe_key` → `dim_cafe`, `product_key` → `dim_product`. `order_date` kept on the fact (no `dim_date`, a deliberate simplification). |
| `warehouse.dim_cafe` | Dimension (SCD) | Surrogate `cafe_key` (IDENTITY) | Natural key `cafe_code`; one row per version of a café |
| `warehouse.dim_product` | Dimension | Surrogate `product_key` (IDENTITY) | Natural key `product_code` (UNIQUE) |

The primary key on the fact enforces the grain: the same product can't appear twice on the same order.

### SCD handling in `dim_cafe`

| Column | SCD type | Rule |
|---|---|---|
| `sales_region` | Type 2 | A change closes the old version (`valid_to` = change date, `is_current` = FALSE) and inserts a new one (`valid_from` = change date, `valid_to` = 9999-12-31) |
| `cafe_name`, `owner_name` | Type 1 | Overwritten on all versions |
| `date_opened` | Type 0 | Kept at its first loaded value; later CRM values are ignored |
| `current_region` | Type 6 | Every version carries the café's current region, for "as it is today" reports |

Facts find their café version with a half-open date range: `valid_from <= order_date AND order_date < valid_to`.
