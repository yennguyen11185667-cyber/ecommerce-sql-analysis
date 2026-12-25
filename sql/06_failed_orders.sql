-- Question: does cash on delivery (COD) fail more often than prepaid?
SELECT o.payment_method,
       COUNT(*)                                                      AS orders,
       ROUND(100.0 * AVG(o.status = 'cancelled'), 1)                 AS cancelled_pct,
       ROUND(100.0 * AVG(o.status = 'returned'), 1)                  AS returned_pct,
       SUM(CASE WHEN o.status <> 'completed' THEN v.order_value END) AS lost_order_value
FROM orders o
JOIN (SELECT order_id, SUM(quantity * unit_price) AS order_value
      FROM order_items GROUP BY order_id) v USING (order_id)
GROUP BY o.payment_method
ORDER BY cancelled_pct + returned_pct DESC;
