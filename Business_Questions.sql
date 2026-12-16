-- =====================================================================
-- Retail Sales Analysis using SQL  (MySQL 8)
-- Tables: sales_transaction, customer_profiles, product_inventory
-- Note: MySQL needs a SPACE after "--" for a comment, so every comment
--       below is written as "-- " (the original "--1." lines were errors).
-- =====================================================================

-- ---------------------------------------------------------------------
-- PART 1: DATA CLEANING
-- ---------------------------------------------------------------------

-- Q1. Identify duplicates in sales_transaction, keep only unique rows,
--     drop the original table and rename the new one.

-- 1a. Find duplicated TransactionIDs
SELECT TransactionID, COUNT(*) AS cnt
FROM sales_transaction
GROUP BY TransactionID
HAVING COUNT(*) > 1;                        -- 2 rows: 4999 and 5000

-- 1b. Total number of extra (duplicate) rows
SELECT COUNT(*) - COUNT(DISTINCT TransactionID) AS duplicate_rows
FROM sales_transaction;                     -- 2  (5,002 -> 5,000)

-- 1c. Rebuild the table with unique rows only
CREATE TABLE sales_transaction_new AS
SELECT DISTINCT *
FROM sales_transaction;

DROP TABLE sales_transaction;

ALTER TABLE sales_transaction_new
RENAME TO sales_transaction;

-- 1d. Stop duplicates coming back
ALTER TABLE sales_transaction
ADD PRIMARY KEY (TransactionID);

SELECT COUNT(*) AS rows_after FROM sales_transaction;   -- 5,000


-- Q2. Find price differences between sales_transaction and
--     product_inventory, and fix them.

-- 2a. Rows where the sale price differs from the inventory price
SELECT s.TransactionID,
       s.ProductID,
       s.Price AS TransactionPrice,
       p.Price AS InventoryPrice
FROM sales_transaction s
JOIN product_inventory p ON s.ProductID = p.ProductID
WHERE s.Price <> p.Price;                   -- 20 rows, all ProductID 51 (9312.00 vs 93.12)

-- 2b. Update to the inventory price
SET SQL_SAFE_UPDATES = 0;

UPDATE sales_transaction s
JOIN product_inventory p ON s.ProductID = p.ProductID
SET s.Price = p.Price
WHERE s.Price <> p.Price;

SET SQL_SAFE_UPDATES = 1;                   -- switch the safety back on

-- 2c. Verify: should return 0
SELECT COUNT(*) AS remaining_mismatches
FROM sales_transaction s
JOIN product_inventory p ON s.ProductID = p.ProductID
WHERE s.Price <> p.Price;


-- Q3. Find NULL values and replace them with 'Unknown'.
--     (The Workbench import wizard can load blanks as '' instead of NULL,
--      so both are checked.)

-- 3a. Count missing locations
SELECT COUNT(*) AS missing_location
FROM customer_profiles
WHERE Location IS NULL OR TRIM(Location) = '';   -- 13

-- 3b. Replace them
SET SQL_SAFE_UPDATES = 0;

UPDATE customer_profiles
SET Location = 'Unknown'
WHERE Location IS NULL OR TRIM(Location) = '';

SET SQL_SAFE_UPDATES = 1;

-- 3c. Verify
SELECT Location, COUNT(*) AS customers
FROM customer_profiles
GROUP BY Location
ORDER BY customers DESC;


-- Q4. Clean the TransactionDate column (stored as TEXT in dd/mm/yy).
--     FIX: CAST('01/01/23' AS DATE) reads the text as yy/mm/dd and returns
--     2001-01-23, so every date was wrong. STR_TO_DATE with the real format
--     is needed. The text column is also replaced, so every later query
--     uses one real DATE column.

-- 4a. Rebuild the table with a proper DATE column
CREATE TABLE sales_transaction_new AS
SELECT TransactionID,
       CustomerID,
       ProductID,
       QuantityPurchased,
       STR_TO_DATE(TransactionDate, '%d/%m/%y') AS TransactionDate,
       Price
FROM sales_transaction;

DROP TABLE sales_transaction;

ALTER TABLE sales_transaction_new
RENAME TO sales_transaction;

ALTER TABLE sales_transaction
ADD PRIMARY KEY (TransactionID);

-- 4b. Verify: no NULL dates, range 2023-01-01 to 2023-07-28
SELECT MIN(TransactionDate)                  AS first_date,
       MAX(TransactionDate)                  AS last_date,
       SUM(TransactionDate IS NULL)          AS null_dates
FROM sales_transaction;


-- ---------------------------------------------------------------------
-- PART 2: ANALYSIS
-- ---------------------------------------------------------------------

-- Q5. Total sales and quantity sold per product.
SELECT ProductID,
       SUM(QuantityPurchased)                  AS TotalUnitsSold,
       ROUND(SUM(Price * QuantityPurchased), 2) AS TotalSales
FROM sales_transaction
GROUP BY ProductID
ORDER BY TotalSales DESC;


-- Q6. Number of transactions per customer (purchase frequency).
SELECT CustomerID,
       COUNT(TransactionID) AS NumberOfTransactions
FROM sales_transaction
GROUP BY CustomerID
ORDER BY NumberOfTransactions DESC;


-- Q7. Category performance (which categories to promote).
SELECT p.Category,
       SUM(s.QuantityPurchased)                       AS TotalUnitsSold,
       ROUND(SUM(s.Price * s.QuantityPurchased), 2)   AS TotalSales,
       ROUND(100 * SUM(s.Price * s.QuantityPurchased)
             / SUM(SUM(s.Price * s.QuantityPurchased)) OVER (), 1) AS SalesSharePct
FROM sales_transaction s
JOIN product_inventory p ON s.ProductID = p.ProductID
GROUP BY p.Category
ORDER BY TotalSales DESC;


-- Q8. Top 10 products by revenue.
SELECT ProductID,
       ROUND(SUM(Price * QuantityPurchased), 2) AS TotalRevenue
FROM sales_transaction
GROUP BY ProductID
ORDER BY TotalRevenue DESC
LIMIT 10;


-- Q9. Bottom 10 products by units sold (at least one unit sold).
SELECT ProductID,
       SUM(QuantityPurchased) AS TotalUnitsSold
FROM sales_transaction
GROUP BY ProductID
HAVING SUM(QuantityPurchased) > 0
ORDER BY TotalUnitsSold ASC
LIMIT 10;


-- Q10. Daily sales trend.
--      FIX: grouped on the real DATE column. The original grouped the TEXT
--      column, so ORDER BY sorted as text ('31/05/23' came before '28/07/23').
SELECT TransactionDate                           AS DateTrans,
       COUNT(TransactionID)                      AS Transaction_count,
       SUM(QuantityPurchased)                    AS TotalUnitsSold,
       ROUND(SUM(Price * QuantityPurchased), 2)  AS TotalSales
FROM sales_transaction
GROUP BY TransactionDate
ORDER BY DateTrans DESC;


-- Q11. Month-on-month sales growth.
--      FIX: grouped by year-month (not MONTH() alone, which would merge
--      the same month of different years) and uses the DATE column.
WITH monthly AS (
    SELECT DATE_FORMAT(TransactionDate, '%Y-%m')       AS month,
           ROUND(SUM(Price * QuantityPurchased), 2)    AS total_sales
    FROM sales_transaction
    GROUP BY DATE_FORMAT(TransactionDate, '%Y-%m')
)
SELECT month,
       total_sales,
       LAG(total_sales) OVER (ORDER BY month)          AS previous_month_sales,
       ROUND((total_sales - LAG(total_sales) OVER (ORDER BY month))
             / LAG(total_sales) OVER (ORDER BY month) * 100, 2) AS mom_growth_percentage
FROM monthly
ORDER BY month;


-- Q12. High-frequency customers (more than 10 transactions and more than 1,000 spent).
SELECT CustomerID,
       COUNT(TransactionID)                      AS NumberOfTransactions,
       ROUND(SUM(Price * QuantityPurchased), 2)  AS TotalSpent
FROM sales_transaction
GROUP BY CustomerID
HAVING COUNT(TransactionID) > 10
   AND SUM(Price * QuantityPurchased) > 1000
ORDER BY TotalSpent DESC;


-- Q13. Occasional customers (2 or fewer transactions).
SELECT CustomerID,
       COUNT(TransactionID)                      AS NumberOfTransactions,
       ROUND(SUM(Price * QuantityPurchased), 2)  AS TotalSpent
FROM sales_transaction
GROUP BY CustomerID
HAVING COUNT(TransactionID) <= 2
ORDER BY NumberOfTransactions ASC, TotalSpent DESC;


-- Q14. Repeat purchases: how often each customer bought the same product.
SELECT CustomerID,
       ProductID,
       COUNT(*) AS TimesPurchased
FROM sales_transaction
GROUP BY CustomerID, ProductID
HAVING COUNT(*) > 1
ORDER BY TimesPurchased DESC;


-- Q15. Customer loyalty: days between first and last purchase.
--      FIX: now uses the corrected DATE column (with the CAST version the
--      gaps came out as ~11,000 days).
SELECT CustomerID,
       MIN(TransactionDate)                                    AS FirstPurchase,
       MAX(TransactionDate)                                    AS LastPurchase,
       DATEDIFF(MAX(TransactionDate), MIN(TransactionDate))    AS DaysBetweenPurchases
FROM sales_transaction
GROUP BY CustomerID
HAVING DaysBetweenPurchases > 0
ORDER BY DaysBetweenPurchases DESC;


-- Q16. Segment customers by total quantity purchased and count each segment.
DROP TABLE IF EXISTS customer_segment;

CREATE TABLE customer_segment AS
SELECT cp.CustomerID,
       COALESCE(SUM(st.QuantityPurchased), 0)               AS total_quantity,
       COALESCE(SUM(st.Price * st.QuantityPurchased), 0)    AS total_spent,
       CASE
           WHEN COALESCE(SUM(st.QuantityPurchased), 0) = 0              THEN 'No Orders'
           WHEN COALESCE(SUM(st.QuantityPurchased), 0) BETWEEN 1 AND 10 THEN 'Low'
           WHEN COALESCE(SUM(st.QuantityPurchased), 0) BETWEEN 11 AND 30 THEN 'Medium'
           ELSE 'High'
       END AS CustomerSegment
FROM customer_profiles cp
LEFT JOIN sales_transaction st ON cp.CustomerID = st.CustomerID
GROUP BY cp.CustomerID;

-- Customers and revenue share per segment (the README table comes from here)
SELECT CustomerSegment,
       COUNT(*)                                                   AS Customers,
       ROUND(SUM(total_spent), 2)                                 AS Revenue,
       ROUND(100 * SUM(total_spent) / SUM(SUM(total_spent)) OVER (), 1) AS RevenueSharePct
FROM customer_segment
GROUP BY CustomerSegment
ORDER BY FIELD(CustomerSegment, 'High', 'Medium', 'Low', 'No Orders');
