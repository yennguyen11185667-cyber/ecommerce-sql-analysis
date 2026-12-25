-- Question: what share of each signup cohort orders again in later months?
-- Any order counts as activity. NULL = the month has not happened yet.
WITH activity AS (
    SELECT DISTINCT
           c.customer_id,
           CAST(substr(c.signup_date, 6, 2) AS INTEGER) AS cohort,
           CAST(substr(o.order_date, 6, 2) AS INTEGER)
             - CAST(substr(c.signup_date, 6, 2) AS INTEGER) AS month_no   -- all data is in 2025
    FROM customers c
    JOIN orders o USING (customer_id)
)
SELECT printf('2025-%02d', cohort) AS cohort_month,
       COUNT(DISTINCT customer_id) AS customers,
       CASE WHEN cohort + 1 <= 12 THEN ROUND(100.0 * SUM(month_no = 1) / COUNT(DISTINCT customer_id), 1) END AS m1_pct,
       CASE WHEN cohort + 2 <= 12 THEN ROUND(100.0 * SUM(month_no = 2) / COUNT(DISTINCT customer_id), 1) END AS m2_pct,
       CASE WHEN cohort + 3 <= 12 THEN ROUND(100.0 * SUM(month_no = 3) / COUNT(DISTINCT customer_id), 1) END AS m3_pct,
       CASE WHEN cohort + 6 <= 12 THEN ROUND(100.0 * SUM(month_no = 6) / COUNT(DISTINCT customer_id), 1) END AS m6_pct
FROM activity
GROUP BY cohort
ORDER BY cohort;
