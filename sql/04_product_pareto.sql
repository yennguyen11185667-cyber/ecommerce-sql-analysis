-- Question: how few products make 80% of revenue?
WITH product_revenue AS (
    SELECT p.product_name, p.category,
           SUM(i.quantity * i.unit_price)                 AS revenue,
           SUM(i.quantity * (i.unit_price - p.unit_cost)) AS gross_profit
    FROM order_items i
    JOIN orders o   USING (order_id)
    JOIN products p USING (product_id)
    WHERE o.status = 'completed'
    GROUP BY p.product_id
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (ORDER BY revenue DESC)                          AS revenue_rank,
           100.0 * SUM(revenue) OVER (ORDER BY revenue DESC, product_name)
                 / SUM(revenue) OVER ()                                       AS cumulative
    FROM product_revenue
)
SELECT revenue_rank, product_name, category, revenue,
       ROUND(100.0 * gross_profit / revenue, 1) AS gross_margin_pct,
       ROUND(cumulative, 1)                     AS cumulative_revenue_pct
FROM ranked
WHERE cumulative - 100.0 * revenue / (SELECT SUM(revenue) FROM product_revenue) < 80
ORDER BY revenue_rank;
