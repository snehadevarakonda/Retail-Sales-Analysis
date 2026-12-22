-- SQLite | Online Retail | GBP
-- Each numbered block runs independently. No changes to the source table.

-- 01. How many cancellation invoices and lines are there?
SELECT COUNT(DISTINCT InvoiceNo) AS cancellation_invoices,
       COUNT(*) AS cancellation_lines,
       COUNT(DISTINCT CustomerID) AS identified_customers
FROM online_retail
WHERE InvoiceNo LIKE 'C%';

-- 02. What share of all invoice numbers are cancellation documents?
WITH counts AS (
    SELECT COUNT(DISTINCT InvoiceNo) AS all_invoices,
           COUNT(DISTINCT CASE WHEN InvoiceNo LIKE 'C%' THEN InvoiceNo END) AS cancellations
    FROM online_retail
)
SELECT *, ROUND(100.0 * cancellations / NULLIF(all_invoices, 0), 2) AS cancellation_invoice_pct
FROM counts;

-- 03. Which negative quantities belong to cancellation invoices?
SELECT CASE WHEN InvoiceNo LIKE 'C%' THEN 'Cancellation' ELSE 'Other' END AS document_type,
       COUNT(*) AS negative_lines,
       SUM(-Quantity) AS units,
       ROUND(SUM(CASE WHEN UnitPrice > 0 THEN -Quantity * UnitPrice ELSE 0 END), 2) AS value_gbp
FROM online_retail
WHERE Quantity < 0
GROUP BY document_type;

-- 04. What remains after subtracting priced cancellation lines?
WITH amounts AS (
    SELECT SUM(CASE WHEN Quantity > 0 THEN Quantity * UnitPrice ELSE 0 END) AS gross,
           SUM(CASE WHEN InvoiceNo LIKE 'C%' AND Quantity < 0
                    THEN -Quantity * UnitPrice ELSE 0 END) AS cancelled
    FROM online_retail
    WHERE UnitPrice > 0
)
SELECT ROUND(gross, 2) AS gross_sales,
       ROUND(cancelled, 2) AS cancellation_value,
       ROUND(gross - cancelled, 2) AS sales_after_cancellations,
       ROUND(100.0 * cancelled / NULLIF(gross, 0), 2) AS cancellation_value_pct
FROM amounts;

-- 05. Which months recorded the most cancellation value?
SELECT SUBSTR(InvoiceDate,7,4) || '-' || SUBSTR(InvoiceDate,4,2) AS sales_month,
       COUNT(DISTINCT InvoiceNo) AS cancellation_invoices,
       ROUND(SUM(-Quantity * UnitPrice), 2) AS cancellation_value
FROM online_retail
WHERE InvoiceNo LIKE 'C%' AND Quantity < 0 AND UnitPrice > 0
GROUP BY sales_month
ORDER BY cancellation_value DESC, sales_month;

-- 06. Which countries recorded the most cancellation value?
SELECT Country, COUNT(DISTINCT InvoiceNo) AS cancellation_invoices,
       ROUND(SUM(-Quantity * UnitPrice), 2) AS cancellation_value
FROM online_retail
WHERE InvoiceNo LIKE 'C%' AND Quantity < 0 AND UnitPrice > 0
GROUP BY Country
ORDER BY cancellation_value DESC, Country
LIMIT 10;

-- 07. Which items need review? Keep service charges visible.
SELECT StockCode, Description, SUM(-Quantity) AS cancelled_units,
       COUNT(DISTINCT InvoiceNo) AS cancellation_invoices,
       ROUND(SUM(-Quantity * UnitPrice), 2) AS cancellation_value
FROM online_retail
WHERE InvoiceNo LIKE 'C%' AND Quantity < 0 AND UnitPrice > 0
GROUP BY StockCode, Description
ORDER BY cancellation_value DESC, StockCode, Description
LIMIT 10;

-- 08. Validate row counts, IDs and date coverage. Dates use DD-MM-YYYY HH:MM.
WITH dated AS (
    SELECT *, SUBSTR(InvoiceDate,7,4)||'-'||SUBSTR(InvoiceDate,4,2)||'-'||SUBSTR(InvoiceDate,1,2) AS day_key
    FROM online_retail
)
SELECT COUNT(*) AS total_rows, MIN(day_key) AS first_date, MAX(day_key) AS last_date,
       COUNT(*) - COUNT(CustomerID) AS missing_customers,
       COUNT(*) - COUNT(Description) AS missing_descriptions,
       COUNT(*) - COUNT(InvoiceNo) AS missing_invoices,
       COUNT(*) - COUNT(StockCode) AS missing_stock_codes,
       SUM(CASE WHEN Quantity < 0 THEN 1 ELSE 0 END) AS negative_lines,
       SUM(CASE WHEN UnitPrice <= 0 THEN 1 ELSE 0 END) AS nonpositive_prices,
       SUM(CASE WHEN InvoiceNo LIKE 'C%' AND Quantity > 0 AND UnitPrice > 0 THEN 1 ELSE 0 END) AS positive_cancellation_lines
FROM dated;

-- 09. How much would removing identical rows change gross sales?
WITH copies AS (
    SELECT Quantity, UnitPrice, COUNT(*) AS n
    FROM online_retail
    GROUP BY InvoiceNo, StockCode, Description, Quantity, InvoiceDate, UnitPrice, CustomerID, Country
), amounts AS (
    SELECT n, CASE WHEN Quantity > 0 AND UnitPrice > 0 THEN Quantity * UnitPrice ELSE 0 END AS amount
    FROM copies
)
SELECT SUM(CASE WHEN n > 1 THEN 1 ELSE 0 END) AS repeated_groups,
       SUM(n-1) AS extra_rows, COUNT(*) AS unique_rows,
       ROUND(100.0 * SUM(n-1) / NULLIF(SUM(n),0),2) AS extra_row_pct,
       ROUND(SUM(n * amount),2) AS original_gross,
       ROUND(SUM(amount),2) AS distinct_gross,
       ROUND(SUM((n-1)*amount),2) AS difference_gbp
FROM amounts;

-- 10. Check the split between known and missing customer IDs.
SELECT CASE WHEN CustomerID IS NULL THEN 'Missing' ELSE 'Known' END AS id_status,
       COUNT(DISTINCT CustomerID) AS customers,
       ROUND(SUM(Quantity * UnitPrice),2) AS revenue,
       ROUND(100.0 * SUM(Quantity * UnitPrice) / NULLIF(SUM(SUM(Quantity * UnitPrice)) OVER (),0),2) AS revenue_pct
FROM online_retail
WHERE Quantity > 0 AND UnitPrice > 0
GROUP BY id_status;

-- 11. Compare customer groups by distinct orders and gross spending.
WITH customer_orders AS (
    SELECT CustomerID, COUNT(DISTINCT InvoiceNo) AS orders, SUM(Quantity * UnitPrice) AS spending
    FROM online_retail
    WHERE Quantity > 0 AND UnitPrice > 0 AND CustomerID IS NOT NULL
    GROUP BY CustomerID
), customer_summary AS (
    SELECT CASE WHEN orders > 1 THEN 'Repeat Customer' ELSE 'One-Time Customer' END AS customer_type,
           COUNT(*) AS customers, SUM(spending) AS revenue
    FROM customer_orders
    GROUP BY customer_type
)
SELECT customer_type, customers,
       ROUND(100.0 * customers / SUM(customers) OVER (),2) AS customer_pct,
       ROUND(revenue,2) AS total_revenue,
       ROUND(100.0 * revenue / NULLIF(SUM(revenue) OVER (),0),2) AS revenue_pct
FROM customer_summary
ORDER BY revenue DESC;

-- 12. Monthly trends and running totals. Check partial months before interpreting growth.
WITH monthly AS (
    SELECT SUBSTR(InvoiceDate,7,4)||'-'||SUBSTR(InvoiceDate,4,2) AS sales_month,
           SUM(Quantity * UnitPrice) AS revenue
    FROM online_retail
    WHERE Quantity > 0 AND UnitPrice > 0
    GROUP BY sales_month
), trends AS (
    SELECT *, LAG(revenue) OVER (ORDER BY sales_month) AS previous_revenue
    FROM monthly
)
SELECT sales_month, ROUND(revenue,2) AS monthly_revenue,
       ROUND(100.0 * (revenue - previous_revenue) / NULLIF(previous_revenue,0),2) AS growth_pct,
       ROUND(SUM(revenue) OVER (ORDER BY sales_month),2) AS running_total
FROM trends
ORDER BY sales_month;

-- 13. Country mix and average order value.
WITH markets AS (
    SELECT Country, COUNT(DISTINCT InvoiceNo) AS orders, SUM(Quantity * UnitPrice) AS revenue
    FROM online_retail
    WHERE Quantity > 0 AND UnitPrice > 0
    GROUP BY Country
)
SELECT Country, orders, ROUND(revenue,2) AS sales,
       ROUND(revenue * 1.0 / NULLIF(orders,0),2) AS avg_order_value,
       ROUND(100.0 * revenue / NULLIF(SUM(revenue) OVER (),0),2) AS sales_pct
FROM markets
ORDER BY revenue DESC, Country;

-- 14. Top five item descriptions per calendar month, including ties and fees.
WITH items AS (
    SELECT SUBSTR(InvoiceDate,7,4)||'-'||SUBSTR(InvoiceDate,4,2) AS sales_month,
           Description, SUM(Quantity * UnitPrice) AS revenue
    FROM online_retail
    WHERE Quantity > 0 AND UnitPrice > 0 AND TRIM(Description) <> ''
    GROUP BY sales_month, Description
), ranked AS (
    SELECT *, DENSE_RANK() OVER (PARTITION BY sales_month ORDER BY revenue DESC) AS item_rank
    FROM items
)
SELECT sales_month, Description, ROUND(revenue,2) AS sales, item_rank
FROM ranked
WHERE item_rank <= 5
ORDER BY sales_month, item_rank, Description;

-- 15. How concentrated was December 2011 cancellation value?
WITH invoices AS (
    SELECT InvoiceNo, SUM(-Quantity * UnitPrice) AS amount
    FROM online_retail
    WHERE InvoiceNo LIKE 'C%' AND Quantity < 0 AND UnitPrice > 0
      AND SUBSTR(InvoiceDate,4,7) = '12-2011'
    GROUP BY InvoiceNo
)
SELECT COUNT(*) AS invoices, ROUND(MAX(amount),2) AS largest_invoice_gbp,
       ROUND(SUM(amount) - MAX(amount),2) AS other_invoices_gbp,
       ROUND(100.0 * MAX(amount) / NULLIF(SUM(amount),0),2) AS largest_share_pct
FROM invoices;

-- 16. Segment known customers by gross spending across the study period.
WITH buyers AS (
    SELECT CustomerID, SUM(Quantity * UnitPrice) AS spent
    FROM online_retail
    WHERE Quantity > 0 AND UnitPrice > 0 AND CustomerID IS NOT NULL
    GROUP BY CustomerID
), segments AS (
    SELECT CASE WHEN spent > 5000 THEN 'High' WHEN spent >= 1000 THEN 'Medium'
                ELSE 'Low' END AS segment,
           COUNT(*) AS customers, SUM(spent) AS sales
    FROM buyers GROUP BY segment
)
SELECT segment, customers, ROUND(sales,2) AS gross_sales,
       ROUND(100.0 * sales / NULLIF(SUM(sales) OVER (),0),2) AS sales_pct
FROM segments ORDER BY sales DESC;

-- 17. Which item codes have the largest cancellation values after excluding selected fees?
-- The exclusion list is illustrative. This is a review list, not a physical return rate.
SELECT StockCode, Description, COUNT(DISTINCT InvoiceNo) AS cancellation_invoices,
       ROUND(SUM(-Quantity * UnitPrice),2) AS cancellation_value
FROM online_retail
WHERE InvoiceNo LIKE 'C%' AND Quantity < 0 AND UnitPrice > 0
  AND StockCode NOT IN ('AMAZONFEE','M','POST','CRUK','BANK CHARGES','D','DOT','S','C2')
GROUP BY StockCode, Description
ORDER BY cancellation_value DESC, StockCode, Description LIMIT 10;
