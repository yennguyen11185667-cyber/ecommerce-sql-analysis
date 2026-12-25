-- Question: can we trust the data? Every count below should be 0.
SELECT 'orders without a customer' AS check_name, COUNT(*) AS bad_rows
FROM orders o LEFT JOIN customers c USING (customer_id) WHERE c.customer_id IS NULL
UNION ALL
SELECT 'orders without items', COUNT(*)
FROM orders o WHERE NOT EXISTS (SELECT 1 FROM order_items i WHERE i.order_id = o.order_id)
UNION ALL
SELECT 'order before signup', COUNT(*)
FROM orders o JOIN customers c USING (customer_id) WHERE o.order_date < c.signup_date
UNION ALL
SELECT 'zero or negative quantity or price', COUNT(*)
FROM order_items WHERE quantity <= 0 OR unit_price <= 0
UNION ALL
SELECT 'unknown order status', COUNT(*)
FROM orders WHERE status NOT IN ('completed', 'cancelled', 'returned');
