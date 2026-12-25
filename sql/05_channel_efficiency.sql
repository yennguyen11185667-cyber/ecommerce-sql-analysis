-- Question: which acquisition channel pays back?
-- CAC = spend / new customers. Gross profit covers completed orders in 2025 only.
-- Each side is aggregated BEFORE joining, to avoid double counting spend.
WITH acquired AS (
    SELECT channel, COUNT(*) AS new_customers FROM customers GROUP BY channel
),
profit AS (
    SELECT c.channel,
           SUM(i.quantity * i.unit_price)                 AS revenue,
           SUM(i.quantity * (i.unit_price - p.unit_cost)) AS gross_profit
    FROM customers c
    JOIN orders o      USING (customer_id)
    JOIN order_items i USING (order_id)
    JOIN products p    USING (product_id)
    WHERE o.status = 'completed'
    GROUP BY c.channel
),
spend AS (
    SELECT channel, SUM(spend) AS spend FROM marketing_spend GROUP BY channel
)
SELECT a.channel,
       a.new_customers,
       COALESCE(s.spend, 0)                                    AS spend,
       ROUND(1.0 * s.spend / a.new_customers)                  AS cac,
       ROUND(1.0 * p.gross_profit / a.new_customers)           AS gross_profit_per_customer,
       ROUND(1.0 * p.gross_profit / s.spend, 2)                AS gross_profit_per_spend
FROM acquired a
JOIN profit p     USING (channel)
LEFT JOIN spend s USING (channel)
ORDER BY gross_profit_per_customer DESC;
