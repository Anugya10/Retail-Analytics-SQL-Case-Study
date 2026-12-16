# 🛒 Retail Sales Analysis using SQL

End-to-end SQL project that cleans a retail dataset, runs exploratory analysis, and turns transaction data into actionable insights on products, sales trends, and customer behavior.

**Dataset:** 5,002 raw transactions · 1,000 customers · 200 products · 1 Jan – 28 Jul 2023 (209 days)
**Tools:** MySQL, MySQL Workbench
**SQL concepts:** CTEs · Window Functions (`LAG`) · Joins · Aggregations · `CASE` · `COALESCE` · Date Functions · DDL/DML

---

## 🎯 Business Problem

The retail company has seen stagnant growth and declining customer engagement. Management wants data-driven answers on product performance, purchasing behavior, segmentation, sales trends, loyalty, and inventory.

## 🗂 Dataset

| Table | Columns | Rows |
|---|---|---|
| `sales_transaction` | TransactionID, CustomerID, ProductID, QuantityPurchased, TransactionDate, Price | 5,002 (5,000 after cleaning) |
| `customer_profiles` | CustomerID, Age, Gender, Location, JoinDate | 1,000 |
| `product_inventory` | ProductID, ProductName, Category, StockLevel, Price | 200 |

---

## 🧹 Part 1: Data Cleaning

| # | Issue | Approach | Result |
|---|---|---|---|
| 1 | Duplicate transactions | `GROUP BY` + `HAVING COUNT(*) > 1`, rebuild with `SELECT DISTINCT` | **2 duplicates** removed (TransactionIDs 4999 and 5000): 5,002 → 5,000 rows |
| 2 | Price mismatch vs inventory | `JOIN` + `UPDATE` to inventory price | **20 rows**, all for **Product 51**, recorded at 9,312.00 instead of 93.12 (a 100x decimal error) |
| 3 | Missing customer location | Replace `NULL` with "Unknown" | **13 customers** (1.3%) updated |
| 4 | Dates stored as text (`dd/mm/yy`) | Rebuild the table with `STR_TO_DATE(TransactionDate, '%d/%m/%y')` (a plain `CAST` reads `01/01/23` as 2001-01-23) | All 5,000 dates parsed, range 2023-01-01 to 2023-07-28 |

> **Data note:** one customer (ID 668) has an age of 131, which is clearly a data-entry error. Age is not used in the analysis, so it was left as is, but it should be fixed at the source.

> **Impact of the price fix:** the 20 incorrect rows overstated revenue by about **507K**. Uncorrected revenue would have been roughly 1.21M instead of the true **702K**, an inflation of about 72%.

---

## 📊 Part 2: Key Results (after cleaning)

**Overall:** 702,004 total revenue · 5,000 transactions · 12,325 units sold · 140.40 average transaction value · 2.5 units per transaction

### Product performance (Q5, Q8, Q9)
- Revenue is **evenly spread** across products. The **top 10 products generate only 10.3%** of revenue (72,102), and the best product (ID 17) is just 1.3% (9,450 from 100 units).
- Product revenue ranges from 484 to 9,450, with a median of 3,289.
- The **10 slowest-moving products** sold between 27 and 39 units each, **345 units combined (2.8% of all units)**.

### Category performance (Q7)

| Category | Revenue | Share | Units |
|---|---|---|---|
| Home & Kitchen | 217,756 | 31.0% | 3,477 |
| Electronics | 177,548 | 25.3% | 3,037 |
| Clothing | 162,874 | 23.2% | 2,810 |
| Beauty & Health | 143,825 | 20.5% | 3,001 |

Beauty & Health sells more units than Clothing but earns less revenue, which points to lower price points.

### Sales trend (Q10, Q11)
- Average daily revenue is **3,359**. The best day was **15 Mar 2023 (4,516)**.

| Month | Revenue | MoM growth |
|---|---|---|
| Jan | 104,289 | n/a |
| Feb | 96,691 | -7.29% |
| Mar | 103,271 | +6.81% |
| Apr | 101,561 | -1.66% |
| May | 102,999 | +1.42% |
| Jun | 102,210 | -0.77% |
| Jul* | 90,982 | -10.99% |

\*July contains only 28 days. Adjusted for days, July's average daily revenue is about 4.6% below June's. Overall, monthly revenue has been flat at around 100K, which matches the "stagnant growth" problem.

### Customer behavior (Q6, Q12, Q13, Q14, Q15)
- **989 of 1,000 customers** made at least one purchase. The median customer has 5 transactions and spends about 653.
- **High-frequency customers** (more than 10 transactions and more than 1,000 spent): **18 customers**, **4.6%** of revenue.
- **Low-frequency customers** (2 or fewer transactions): **130 customers (13%)**: 39 bought once, 91 bought twice. They account for 4.2% of revenue.
- The top 100 customers (10%) generate **21.8%** of revenue, so spend is only mildly concentrated.
- **Repeat purchases:** 70 customer-product pairs were bought more than once, across 68 customers.
- **Loyalty:** 950 customers have a purchase history longer than 0 days, with an average span of about 130 days and a maximum of 208 days. 139 customers span 180+ days.

### Customer segmentation (Q16)
Segments are based on total units purchased.

| Segment | Rule | Customers | Share of revenue |
|---|---|---|---|
| No Orders | 0 units | 11 | 0% |
| Low | 1 to 10 | 423 | 23.1% |
| Medium | 11 to 30 | 559 | 74.7% |
| High | 31+ | 7 | 2.2% |

---

## 💡 Insights & Recommendations

1. **Data quality directly affects revenue reporting.** A single decimal error inflated revenue by roughly 72%. Centralize pricing, use `DECIMAL(10,2)`, add range checks, and enforce primary keys to block duplicates.
2. **Growth won't come from a few star products.** Revenue is broadly distributed, so growth depends on customer volume, repeat purchases, and basket size rather than on a handful of bestsellers.
3. **Prioritize Home & Kitchen and Electronics** in marketing (56% of revenue combined). Review pricing in Beauty & Health, where volume is healthy but revenue per unit is low.
4. **Move Medium customers toward High.** The Medium segment drives about 75% of revenue, so loyalty rewards and bundles targeting this group offer the largest upside.
5. **Re-engage the 130 low-frequency customers** with discounts and personalized offers, and run activation campaigns for the **11 customers with no orders**.
6. **Clear slow-movers** (the bottom 10 products) through bundling or discounting, and reduce their stock.
7. **Investigate the Feb and Jul dips**, and study what drove the March peak so it can be repeated.
8. **Make location a required field** at registration, and add an age range check (one record shows age 131).

---

## 📁 Files

- `Business_Questions.sql`: all 16 queries
- `sales_transaction.csv`, `customer_profiles.csv`, `product_inventory.csv`: raw data

## 🚀 Tech Stack

MySQL · MySQL Workbench
