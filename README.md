# Electronics Store Profit Analysis (SQLite + Excel)

A comparison of profit margins for a fictional electronics store. The project covers data-quality checks, a documented cleaning step, core analysis questions, a sensitivity check, data validation and an Excel chart.

**Author:** Dewang Rangga Bentar | **Date:** 2027-01-01 | **Tools:** SQLite (DB Browser for SQLite), Microsoft Excel

![Bar chart of total profit by sub-category, with Laptops lowest](images/subcategory_profit.png)

*Profit by sub-category. Laptops have the highest sales (32,246.68 USD) but the lowest profit (136.16 USD). Includes the flagged Monitors line.*

## Question

Where does the store sell a lot but earn little or lose money?

## Data

- **Source:** synthetic data generated for practice. The company and sales data are fictional. Patterns in the data reflect how it was generated, so findings do not describe real transactions.
- **File:** `data/electronics_order_lines.csv`, loaded into one SQLite table called `order_lines`.
- **Size:** 204 raw rows, 115 orders, 95 dates, 4 regions, 4 categories, 8 sub-categories.

| Column | Meaning |
|---|---|
| order_id | Unique code for each order |
| line_no | Line number within the order |
| order_date | Date an order is placed |
| region | Sales region: North, South, East or West |
| category | Grouping of products sold by the company |
| sub_category | Product type within a category |
| quantity | Amount of units sold |
| sales | Record of revenue after discount |
| discount | Fraction off the price: 0, 0.1, 0.2 or 0.3 |
| profit | Profit on the order line (USD); can be negative |

Full definitions and data types are in the [data dictionary](data/data_dictionary.md).

## Allowed values and business rules

- Regions (North, South, East, West)
- Categories (Accessories, Audio, Computers, Phones)
- Discount values (0, 0.1, 0.2, 0.3)
- Each sub-category belongs to one category
- Each (order_id, line_no) pair is unique after cleaning

## Data-quality log

| Issue | Rows affected | Decision |
|---|---|---|
| Blank regions | 3 | Labelled UNKNOWN, kept, and excluded from region comparisons. Two are in orders (EL-1043, EL-1056) with a region on another line; not filled in |
| Region label variants | 6 | Standardised with `UPPER(TRIM())` |
| Category label variants | 4 | Standardised with `UPPER(TRIM())` |
| Duplicate rows (EL-1035, EL-1071, EL-1089, EL-1101) | 4 extra copies | Removed with `SELECT DISTINCT` |
| EL-1092 line 1: price per unit about 7x the Monitors average | 1 | Kept and flagged |

**Cleaned data:** 200 rows in the view `order_lines_clean`.

**Why EL-1092 line 1 was kept and flagged.** This line is a suspected data entry error (cause unconfirmed). Excluding it moves total margin from 10.81% to 11.00% and Monitors margin from 12.33% to 14.01%, without changing the sub-category ranking.

## Metric definitions

| Metric | Definition | Note |
|---|---|---|
| laptop_share_pct | `100.0 * laptop sales / SUM(sales)` | Share of a region's sales; used for the mix check |
| order_lines | `COUNT(*)` | One order can have several lines |
| orders | `COUNT(DISTINCT order_id)` | Unique orders |
| price_per_unit | `ROUND((sales * 1.0 / quantity) / (1 - discount), 2)` | Before discount; used for the outlier check |
| profit_margin_pct | `ROUND(100.0 * SUM(profit) / SUM(sales), 2)` | Weighted by sales |
| total_profit | `SUM(profit)` | USD; losses are subtracted |
| total_sales | `SUM(sales)` | USD, after discount |

## Bottom line

Profit is weakest on laptops, which have the highest sales but keep only 0.42% as profit, and on lines with a 30% discount, which lose money overall. A manager should review laptop pricing and 20% to 30% discounts first, and check South's higher margin before acting on it.

## Key findings

1. **Laptops sell the most but earn the least.** They bring 32,246.68 USD in sales (n = 22 lines) but keep only 0.42% as profit. This doesn't show whether pricing, discounts or costs are the cause.
2. **Profit margins decrease sharply when discounts are applied.** Margin falls from 22.05% at no discount to -14.08% at 0.3 discount. Laptops follow a similar pattern, losing money at 0.2 (-6.89%) and 0.3 (-22.9%) discount, though each laptop group has under 10 lines. Still, this doesn't prove that discounts alone cause the losses, since costs and product mix may also contribute.
3. **South has the highest profit margin.** North, West and East have similar margins (9.58% to 10.26%), too close to rank. South is higher (12.93%), but this doesn't show why.

## Sensitivity check

Without EL-1092 line 1, total margin is 11.00% (vs 10.81%) and Monitors margin is 14.01% (vs 12.33%). The sub-category ranking is unchanged.

## Validation

- **Row reconciliation.** 204 raw rows - 4 exact duplicates = 200 rows, matching the view.
- **Unique IDs.** No duplicate (`order_id`, `line_no`) pairs in the cleaned view.
- **Distinct values.** 200 rows, 5 region values (4 regions + UNKNOWN), 4 categories, 1 flagged row.
- **Spreadsheet cross-check.** Sub-category profits summed in Excel give 10,504.68 USD, matching the SQL total.

## Limitations

- **Synthetic data.** Patterns reflect how the data was generated, not a real store.
- **Small groups.** Each laptop discount group has under 10 lines.
- **Region comparison.** 3 lines with an unknown region are excluded, and the reason for South's higher margin was not established.
- **No cost column.** The table shows profit per line but not what makes up the cost.
- **Flagged value.** EL-1092 line 1 is kept, although its sales value is suspected to be wrong.
- **Associations only.** The findings do not prove what causes low profit.

## Repository structure

```
electronics-profit-analysis/
├── data/
│   ├── data_dictionary.md
│   ├── electronics_order_lines.csv
│   └── electronics_order_lines_clean.csv
├── images/
│   └── subcategory_profit.png
├── sql/
│   └── electronics.sql
└── README.md
```

## How to reproduce

1. In DB Browser for SQLite, create `electronics.db` and import `data/electronics_order_lines.csv` as a table named `order_lines`, with column names in the first line. Import it only once, or the rows will double.
2. Run `sql/electronics.sql` from top to bottom. Part B creates the `order_lines_clean` view, which should return 200 rows.
3. Export the F1 result as CSV and chart it in Excel. If numbers import as text, set the decimal separator to a point.

## Possible next steps

- Compare discount levels and product mix across regions to explore South's higher margin.
- Add product cost data to see why laptop margins are so low.
- Check the sales value of EL-1092 line 1 against a source record, if one were available.