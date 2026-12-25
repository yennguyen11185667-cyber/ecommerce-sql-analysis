-- Question: how is revenue growing month by month?
-- Revenue = completed orders only.
WITH monthly AS (
    SELECT substr(o.order_date, 1, 7)       AS month,
           COUNT(DISTINCT o.order_id)       AS orders,
           SUM(i.quantity * i.unit_price)   AS revenue
    FROM orders o
    JOIN order_items i USING (order_id)
    WHERE o.status = 'completed'
    GROUP BY 1
)
SELECT month,
       orders,
       revenue,
       ROUND(1.0 * revenue / orders)                                            AS avg_order_value,
       ROUND(100.0 * revenue / LAG(revenue) OVER (ORDER BY month) - 100, 1)     AS mom_growth_pct,
       SUM(revenue) OVER (ORDER BY month)                                       AS revenue_ytd
FROM monthly
ORDER BY month;
