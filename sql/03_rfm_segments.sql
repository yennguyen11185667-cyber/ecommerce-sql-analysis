-- Question: which customers should CRM focus on?
-- Recency uses quartiles; frequency uses fixed bands because most customers have 1-2 orders.
WITH per_customer AS (
    SELECT o.customer_id,
           CAST(julianday('2026-01-01') - julianday(MAX(o.order_date)) AS INTEGER) AS recency_days,
           COUNT(DISTINCT o.order_id)     AS frequency,
           SUM(i.quantity * i.unit_price) AS monetary
    FROM orders o
    JOIN order_items i USING (order_id)
    WHERE o.status = 'completed'
    GROUP BY o.customer_id
),
scored AS (
    SELECT *, NTILE(4) OVER (ORDER BY recency_days, customer_id) AS r_quartile   -- 1 = most recent
    FROM per_customer
),
segmented AS (
    SELECT *,
           CASE WHEN frequency >= 3 AND r_quartile <= 2 THEN '1 Loyal'
                WHEN frequency >= 3                     THEN '2 Loyal, at risk'
                WHEN frequency = 2                      THEN '3 Developing'
                WHEN r_quartile <= 2                    THEN '4 Recent, one order'
                ELSE                                         '5 Lapsed, one order' END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                                                         AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1)               AS customer_pct,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1)     AS revenue_pct,
       ROUND(AVG(monetary))                                             AS avg_revenue,
       ROUND(AVG(recency_days))                                         AS avg_recency_days
FROM segmented
GROUP BY segment
ORDER BY segment;
