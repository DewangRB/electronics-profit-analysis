# Data dictionary (synthetic data)

Table `order_lines`: one row per order line from a fictional electronics store, 2025. Money is in USD.

| Column | Type | Meaning |
|---|---|---|
| order_id | TEXT | Order identifier; repeats across its lines |
| line_no | INTEGER | Line number within the order |
| order_date | TEXT | YYYY-MM-DD |
| region | TEXT | North, South, East, West |
| category | TEXT | Phones, Computers, Audio, Accessories |
| sub_category | TEXT | Two per category |
| quantity | INTEGER | Units sold |
| sales | REAL | Line revenue after discount |
| discount | REAL | 0, 0.1, 0.2 or 0.3 (fraction) |
| profit | REAL | Line profit; can be negative |

Unique key after cleaning: (order_id, line_no).
