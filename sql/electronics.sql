-- Project  : Electronics Store Profit Analysis
-- Database : electronics.db (SQLite)
-- Table    : order_lines (raw), order_lines_clean (view)
-- Author   : Dewang Rangga Bentar (@DewangRB)
-- Date     : 2027-01-01
-- Purpose  : Profit margin analysis through a breakdown of several financial aspects.
-- Run order: Import electronics_order_lines.csv into table order_lines first, then run top 
--            to bottom: A quality checks, B cleaning view, C analysis, D extras, E validation,
--            F exports.

-- PART A: DATA QUALITY CHECKS

-- A1. Size and coverage
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT order_id) AS order_ids,
       COUNT(DISTINCT order_date) dates,
       COUNT(DISTINCT region) AS regions,
       COUNT(DISTINCT category) AS categories,
       COUNT(DISTINCT sub_category) AS sub_categories
FROM order_lines;
-- Result: 204 rows | 115 ids | 95 dates | 9 regions | 8 categories | 8 sub categories.

-- A2. Blank rows
SELECT COUNT(*) blank_rows
FROM order_lines
WHERE order_id IS NULL OR order_id = ''
   OR line_no IS NULL OR line_no = ''
   OR order_date IS NULL OR order_date = ''
   OR region IS NULL OR region = ''
   OR category IS NULL OR category = ''
   OR sub_category IS NULL OR sub_category = ''
   OR quantity IS NULL OR quantity = ''
   OR sales IS NULL OR sales = ''
   OR discount IS NULL OR discount = ''
   OR profit IS NULL OR profit = '';
-- Result: 3 rows in the 'region' column, no blanks in other columns.

-- A3. Negative values
-- Number of negative data
SELECT SUM(line_no < 0) AS neg_lines,
       SUM(quantity < 0) AS neg_quantities,
       SUM(sales < 0) AS neg_sales,
       SUM(discount < 0) AS neg_discounts,
       SUM(profit < 0) AS neg_profits
FROM order_lines;
-- Result: 28 lines have negative profit, which the data dictionary allows.

-- Total amount of negative profits
SELECT SUM(profit) AS neg_profits
FROM order_lines
WHERE profit < 0;
-- Result: -2273.18.

-- A4. Minimum and maximum values
-- Minimum Values
SELECT MIN(line_no) AS min_lines,
       MIN(quantity) AS min_quantities,
       MIN(sales) AS min_sales,
       MIN(discount) AS min_discounts,
       MIN(profit) AS min_profits
FROM order_lines;
-- Result: line number: 1, quantity: 1, sales: 17.44, discount: 0.0, profits: -391.07.

-- Maximum Values
SELECT MAX(line_no) AS max_lines,
       MAX(quantity) AS max_quantities,
       MAX(sales) AS max_sales,
       MAX(discount) AS max_discounts,
       MAX(profit) AS max_profits
FROM order_lines;
-- Result: line number: 3, quantity: 8, sales: 2578.64, discount: 0.3, profits: 404.98.

-- A5. Label check
-- List of labels as stored
-- Region
SELECT region,
       COUNT(*) AS row_count
FROM order_lines
GROUP BY region
ORDER BY region;
-- Result: 9 region labels, 6 rows with a case or extra-space variant, plus 3 blank rows.

-- Category
SELECT category,
       COUNT(*) AS row_count
FROM order_lines
GROUP BY category
ORDER BY category;
-- Result: 8 category labels, 4 rows with a case or extra-space variant.

-- Corrected labels with UPPER and TRIM
-- Region
SELECT UPPER(TRIM(region)) AS region_clean,
       COUNT(*) AS row_count
FROM order_lines
GROUP BY region_clean
ORDER BY region_clean;
-- Result: 4 regions plus 3 rows with blank region after cleaning.

-- Category
SELECT UPPER(TRIM(category)) AS category_clean,
       COUNT(*) AS row_count
FROM order_lines
GROUP BY category_clean
ORDER BY category_clean;
-- Result: 4 categories after cleaning.

-- A6. Duplicate rows
SELECT order_id, line_no, order_date, region, category,
       sub_category, quantity, sales, discount, profit, COUNT(*) AS times_seen
FROM order_lines
GROUP BY order_id, line_no, order_date, region, category,
       sub_category, quantity, sales, discount, profit
HAVING COUNT(*) > 1;
-- Result: 4 extra copies for 4 order lines (EL-1035, EL-1071, EL-1089, EL-1101).

-- A7. Business rule check
-- Allowed discount values
SELECT discount,
       COUNT(*) AS total_rows
FROM order_lines
GROUP BY discount;
-- Result: only 0, 0.1, 0.2 and 0.3 appear (84, 52, 43 and 25 rows).

-- Sub category for one category
SELECT sub_category,
       UPPER(TRIM(category)) AS category_clean
FROM order_lines
GROUP BY sub_category, category_clean
ORDER BY category_clean;
-- Result: each sub-category belong to only one category.

-- Order-level date and region consistency check
SELECT order_id,
       COUNT(*) AS total_lines,
       COUNT(DISTINCT order_date) AS distinct_dates,
       COUNT(DISTINCT COALESCE(UPPER(TRIM(region)), 'UNKNOWN')) AS distinct_regions
FROM order_lines
GROUP BY order_id
HAVING COUNT(DISTINCT order_date) > 1
OR COUNT(DISTINCT COALESCE(UPPER(TRIM(region)), 'UNKNOWN')) > 1;

SELECT * FROM order_lines
WHERE order_id IN ('EL-1043', 'EL-1056')
ORDER BY order_id, line_no;
-- Result: dates are consistent; EL-1043 and EL-1056 each have one blank and one named region.

-- Order ID and line number uniqueness
SELECT order_id,
       line_no,
       COUNT(*) AS times_seen
FROM (SELECT DISTINCT * FROM order_lines)
GROUP BY order_id, line_no
HAVING COUNT(*) > 1;
-- Result: No rows.

-- A8. Outliers: price per unit before discount
SELECT sub_category,
       COUNT(*) AS order_lines,
       ROUND(MIN((sales * 1.0 / quantity) / (1 - discount)), 2) AS min_price,
       ROUND(AVG((sales * 1.0 / quantity) / (1 - discount)), 2) AS avg_price,
       ROUND(MAX((sales * 1.0 / quantity) / (1 - discount)), 2) AS max_price
FROM order_lines
GROUP BY sub_category
ORDER BY max_price DESC;
-- Result: Monitors max is 2070.25 vs average 295.32. Other sub-category maxima are within about 10% of average.

SELECT order_id, line_no, category, sub_category, quantity, sales, discount, profit,
       ROUND((sales * 1.0 / quantity) / (1 - discount), 2) AS price_per_unit
FROM order_lines
WHERE sub_category = 'Monitors'
ORDER BY price_per_unit DESC
LIMIT 3;
-- Result: EL-1092 line 1 is 2070.25 vs about 240 for the next two rows;
-- suspected data entry error, cause unconfirmed. Kept and flagged.

-- PART B: CLEANING VIEW

-- Create view order_lines_clean (flagged EL-1092)
DROP VIEW IF EXISTS order_lines_clean;

CREATE VIEW order_lines_clean AS
SELECT DISTINCT order_id,
                line_no,
                order_date,
                UPPER(COALESCE(NULLIF(TRIM(region), ''), 'UNKNOWN')) AS region,
                UPPER(TRIM(category)) AS category,
                sub_category,
                quantity,
                sales,
                discount,
                profit,
                CASE
                     WHEN order_id = 'EL-1092' AND line_no = 1
                     THEN 'CHECK'
                     ELSE 'OK'
                END AS data_quality_flag
FROM order_lines;

-- Checking the size of cleaned data
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT region) AS regions,
       COUNT(DISTINCT category) AS categories,
       SUM(data_quality_flag = 'CHECK') AS flagged_rows
FROM order_lines_clean;
-- Result: 200 rows, 5 regions, 4 categories, 1 flagged_rows.

-- PART C: CORE ANALYSIS

-- C1. Total sales, total profit and profit margin
SELECT COUNT(*) AS order_lines,
       COUNT(DISTINCT order_id) AS orders,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean;
-- Result: 200 order lines, 115 orders, 97157.2 in total sales, 10504.68 in total profit, with 10.81% profit margin.

-- A manager would evaluate where profit is lost, because the store keeps around $10.81 from every $100 in sales,
-- but this total doesn't tell which specific products, discounts, or regions are responsible for that.

-- C2. Sales, profit and margin by category and sub-category
-- Category
SELECT category,
       COUNT(DISTINCT order_id) AS orders,
       COUNT(*) AS order_lines,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
GROUP BY category
ORDER BY profit_margin_pct DESC;
-- Result: Accessories generate the highest profit margin (27.52%).
--         Computers has the highest sales (45923.41) and the lowest margin (3.97%).

-- Sub-category
SELECT sub_category,
       COUNT(DISTINCT order_id) AS orders,
       COUNT(*) AS order_lines,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
GROUP BY sub_category
ORDER BY profit_margin_pct DESC;
-- Result: Phone cases generate the highest profit margin (37.81%).
--         Laptops have the highest sales (32246.68) and the lowest margin (0.42%).

-- A manager would investigate laptop (which falls into Computers category) pricing, discounts and costs,
-- because laptops bring the most sales (32,246.68) but keep only 0.42% as profit. This doesn't show which of those causes the low margin.

-- C3.Profit by discount level
-- Profit margin sorted by discount level
SELECT discount,
       COUNT(*) AS order_lines,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
GROUP BY discount
ORDER BY discount ASC;
-- Result: margin falls from 22.05% at no discount to -14.08% at 0.3 discount.

-- Laptop only, by discount level
SELECT discount,
       COUNT(*) AS order_lines,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
WHERE sub_category = 'Laptops'
GROUP BY discount
ORDER BY discount ASC;
-- Result: laptops lose money at 0.2 (-6.89%) and 0.3 (-22.9%) discount.
-- Caution: each laptop group has under 10 lines.

-- A manager would review discounts of 20% and 30%, especially on laptops, because the store's margin is only 1.68% at 20% 
-- and -14.08% at 30%. This doesn't prove that discounts alone cause the losses, since costs and product mix may also contribute.

-- C4. Profit margin by region
SELECT region,
       COUNT(*) AS order_lines,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct,
       MIN(profit) AS min_profit,
       MAX(profit) AS max_profit
FROM order_lines_clean
WHERE region <> 'UNKNOWN'
GROUP BY region
ORDER BY profit_margin_pct DESC;
-- Result: North, West and East margins are similar (9.58% to 10.26%). South is higher (12.93%).
-- Caution: the gaps between the first three are too small to trust.

-- Product mix check: laptop share by region
SELECT region,
       ROUND(100.0 * SUM(CASE WHEN sub_category = 'Laptops' THEN sales ELSE 0 END)
             / SUM(sales), 2) AS laptop_share_pct,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
WHERE region <> 'UNKNOWN'
GROUP BY region
ORDER BY laptop_share_pct;
-- Result: South has the highest laptop share (45.82%) and the highest margin (12.93%),
-- so laptop share does not explain its higher margin.

-- A manager would check whether South's higher margin holds up before acting on it, 
-- because it is 12.93% against 9.58–10.26% elsewhere, even though East has a similar laptop share. 
-- This doesn't show whether pricing, discounts, costs or other product differences explain the gap.

-- PART D: EXTRAS

-- D1. Sensitivity check: total margin without the flagged row
SELECT COUNT(*) AS order_lines,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
WHERE data_quality_flag = 'OK';

-- D2. Sensitivity check: sub-category margins without the flagged row
SELECT sub_category,
       ROUND(SUM(sales), 2) AS total_sales,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
WHERE data_quality_flag = 'OK'
GROUP BY sub_category
ORDER BY profit_margin_pct DESC;
-- Result: without EL-1092 line 1, total margin is 11.00% (vs 10.81%) and
-- Monitors margin is 14.01% (vs 12.33%). The sub-category ranking is unchanged.

-- PART E: VALIDATION

-- E1. Row reconciliation
-- Raw
SELECT COUNT(*) AS raw_rows
FROM order_lines;

-- Distinct raw
SELECT COUNT(*) AS distinct_raw_rows
FROM (
    SELECT DISTINCT *
    FROM order_lines
) AS d;

-- View
SELECT COUNT(*) AS view_rows
FROM order_lines_clean;
-- Result: 204 raw rows - 4 exact duplicates = 200 rows, matching the view.

-- E2. Unique key check
SELECT order_id,
       line_no,
       COUNT(*) AS times_seen
FROM order_lines_clean
GROUP BY order_id, line_no
HAVING COUNT(*) > 1;
-- Result: no rows; each (order_id, line_no) pair is unique.

-- E3. Distinct values
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT region) AS regions,
       COUNT(DISTINCT category) AS categories,
       SUM(data_quality_flag = 'CHECK') AS flagged_rows
FROM order_lines_clean;
-- Result: 200 rows, 5 region values (4 regions + UNKNOWN), 4 categories, 1 flagged row.

-- PART F: EXPORTS FOR CSV

-- F1. Sub category profit
SELECT sub_category,
       COUNT(*) AS order_lines,
       ROUND(SUM(profit), 2) AS total_profit,
       ROUND(100.0 * SUM(profit) / SUM(sales), 2) AS profit_margin_pct
FROM order_lines_clean
GROUP BY sub_category
ORDER BY total_profit DESC;

-- F2. Cleaned data export
SELECT *
FROM order_lines_clean
ORDER BY order_id, line_no;
