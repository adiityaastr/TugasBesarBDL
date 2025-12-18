-- =====================================================
-- CONTOH QUERY KRITIS
-- Query-query penting untuk operasi sehari-hari
-- =====================================================

-- =====================================================
-- 1. QUERY JOIN - Order dengan Customer dan Payment Details
-- =====================================================

SELECT 
    o.id AS order_id,
    o.order_number,
    o.order_date,
    o.total_amount,
    o.status AS order_status,
    u.username AS customer_username,
    u.email AS customer_email,
    up.first_name || ' ' || up.last_name AS customer_name,
    p.status AS payment_status,
    p.amount AS payment_amount,
    pm.name AS payment_method,
    COUNT(oi.id) AS item_count
FROM transaction_schema.orders o
JOIN user_schema.users u ON o.customer_id = u.id
LEFT JOIN user_schema.user_profiles up ON u.id = up.user_id
LEFT JOIN payment_schema.payments p ON o.id = p.order_id
LEFT JOIN payment_schema.payment_methods pm ON p.payment_method_id = pm.id
LEFT JOIN transaction_schema.order_items oi ON o.id = oi.order_id
GROUP BY 
    o.id, o.order_number, o.order_date, o.total_amount, o.status,
    u.username, u.email, up.first_name, up.last_name,
    p.status, p.amount, pm.name
ORDER BY o.order_date DESC;

-- =====================================================
-- 2. SUBQUERY - Products dengan Average Rating
-- =====================================================

SELECT 
    p.id,
    p.name,
    p.price,
    pc.name AS category_name,
    pi.stock_quantity,
    pi.available_quantity,
    (
        SELECT AVG(rating)::DECIMAL(3,2)
        FROM product_schema.product_reviews pr
        WHERE pr.product_id = p.id
          AND pr.is_approved = TRUE
    ) AS average_rating,
    (
        SELECT COUNT(*)
        FROM product_schema.product_reviews pr
        WHERE pr.product_id = p.id
          AND pr.is_approved = TRUE
    ) AS review_count
FROM product_schema.products p
LEFT JOIN product_schema.product_categories pc ON p.category_id = pc.id
LEFT JOIN product_schema.product_inventory pi ON p.id = pi.product_id
WHERE p.is_active = TRUE
ORDER BY average_rating DESC NULLS LAST;

-- =====================================================
-- 3. AGGREGATION - Sales Report per Category
-- =====================================================

SELECT 
    pc.name AS category_name,
    COUNT(DISTINCT o.id) AS total_orders,
    COUNT(oi.id) AS total_items_sold,
    SUM(oi.subtotal) AS total_revenue,
    AVG(oi.price) AS average_product_price,
    MIN(o.order_date) AS first_sale_date,
    MAX(o.order_date) AS last_sale_date
FROM product_schema.product_categories pc
JOIN product_schema.products p ON pc.id = p.category_id
JOIN transaction_schema.order_items oi ON p.id = oi.product_id
JOIN transaction_schema.orders o ON oi.order_id = o.id
WHERE o.status = 'delivered'
GROUP BY pc.id, pc.name
ORDER BY total_revenue DESC;

-- =====================================================
-- 4. WINDOW FUNCTION - Customer Order History dengan Ranking
-- =====================================================

SELECT 
    u.id AS customer_id,
    u.username,
    o.id AS order_id,
    o.order_number,
    o.order_date,
    o.total_amount,
    o.status,
    SUM(o.total_amount) OVER (PARTITION BY u.id ORDER BY o.order_date) AS cumulative_spending,
    ROW_NUMBER() OVER (PARTITION BY u.id ORDER BY o.order_date DESC) AS order_rank,
    COUNT(*) OVER (PARTITION BY u.id) AS total_orders_by_customer
FROM user_schema.users u
JOIN transaction_schema.orders o ON u.id = o.customer_id
ORDER BY u.id, o.order_date DESC;

-- =====================================================
-- 5. COMPLEX JOIN - Order Details dengan Product Info
-- =====================================================

SELECT 
    o.id AS order_id,
    o.order_number,
    o.order_date,
    o.status,
    o.total_amount,
    oi.id AS item_id,
    p.name AS product_name,
    p.sku AS product_sku,
    pc.name AS category_name,
    oi.quantity,
    oi.price AS unit_price,
    oi.subtotal AS item_total,
    s.tracking_number,
    s.status AS shipment_status,
    st.location AS current_location,
    st.timestamp AS last_update
FROM transaction_schema.orders o
JOIN transaction_schema.order_items oi ON o.id = oi.order_id
JOIN product_schema.products p ON oi.product_id = p.id
LEFT JOIN product_schema.product_categories pc ON p.category_id = pc.id
LEFT JOIN logistics_schema.shipments s ON o.id = s.order_id
LEFT JOIN logistics_schema.shipment_tracking st ON s.id = st.shipment_id
WHERE o.id = 1  -- Replace with actual order_id
ORDER BY oi.id;

-- =====================================================
-- 6. SUBQUERY dengan EXISTS - Customers dengan Orders
-- =====================================================

SELECT 
    u.id,
    u.username,
    u.email,
    up.first_name,
    up.last_name,
    (
        SELECT COUNT(*)
        FROM transaction_schema.orders o
        WHERE o.customer_id = u.id
    ) AS total_orders,
    (
        SELECT SUM(total_amount)
        FROM transaction_schema.orders o
        WHERE o.customer_id = u.id
          AND o.status = 'delivered'
    ) AS total_spent
FROM user_schema.users u
LEFT JOIN user_schema.user_profiles up ON u.id = up.user_id
WHERE EXISTS (
    SELECT 1
    FROM transaction_schema.orders o
    WHERE o.customer_id = u.id
)
ORDER BY total_spent DESC NULLS LAST;

-- =====================================================
-- 7. CASE STATEMENT - Order Status Summary
-- =====================================================

SELECT 
    CASE 
        WHEN o.status = 'pending' THEN 'Menunggu Pembayaran'
        WHEN o.status = 'paid' THEN 'Sudah Dibayar'
        WHEN o.status = 'processing' THEN 'Sedang Diproses'
        WHEN o.status = 'shipped' THEN 'Sedang Dikirim'
        WHEN o.status = 'delivered' THEN 'Sudah Diterima'
        WHEN o.status = 'cancelled' THEN 'Dibatalkan'
        ELSE 'Status Tidak Dikenal'
    END AS status_label,
    COUNT(*) AS order_count,
    SUM(o.total_amount) AS total_amount,
    AVG(o.total_amount) AS average_amount
FROM transaction_schema.orders o
GROUP BY o.status
ORDER BY order_count DESC;

-- =====================================================
-- 8. DATE FUNCTIONS - Monthly Sales Trend
-- =====================================================

SELECT 
    DATE_TRUNC('month', order_date) AS month,
    TO_CHAR(DATE_TRUNC('month', order_date), 'YYYY-MM') AS month_label,
    COUNT(*) AS total_orders,
    COUNT(DISTINCT customer_id) AS unique_customers,
    SUM(total_amount) AS total_revenue,
    AVG(total_amount) AS average_order_value,
    SUM(CASE WHEN status = 'delivered' THEN total_amount ELSE 0 END) AS completed_revenue,
    SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders
FROM transaction_schema.orders
WHERE order_date >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month DESC;

-- =====================================================
-- 9. UNION - Combined Product and Order Statistics
-- =====================================================

SELECT 
    'Product' AS type,
    COUNT(*) AS count,
    SUM(CASE WHEN is_active THEN 1 ELSE 0 END) AS active_count
FROM product_schema.products

UNION ALL

SELECT 
    'Order' AS type,
    COUNT(*) AS count,
    SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END) AS active_count
FROM transaction_schema.orders

UNION ALL

SELECT 
    'User' AS type,
    COUNT(*) AS count,
    SUM(CASE WHEN is_active THEN 1 ELSE 0 END) AS active_count
FROM user_schema.users;

-- =====================================================
-- 10. CTE (Common Table Expression) - Product Performance Analysis
-- =====================================================

WITH product_sales AS (
    SELECT 
        p.id AS product_id,
        p.name AS product_name,
        COUNT(DISTINCT oi.order_id) AS order_count,
        SUM(oi.quantity) AS total_quantity_sold,
        SUM(oi.subtotal) AS total_revenue,
        AVG(oi.price) AS average_selling_price
    FROM product_schema.products p
    JOIN transaction_schema.order_items oi ON p.id = oi.product_id
    JOIN transaction_schema.orders o ON oi.order_id = o.id
    WHERE o.status = 'delivered'
    GROUP BY p.id, p.name
),
product_inventory_status AS (
    SELECT 
        p.id AS product_id,
        pi.stock_quantity,
        pi.available_quantity,
        pi.reorder_level,
        CASE 
            WHEN pi.available_quantity = 0 THEN 'Out of Stock'
            WHEN pi.available_quantity <= pi.reorder_level THEN 'Low Stock'
            ELSE 'In Stock'
        END AS stock_status
    FROM product_schema.products p
    LEFT JOIN product_schema.product_inventory pi ON p.id = pi.product_id
)
SELECT 
    ps.product_id,
    ps.product_name,
    ps.order_count,
    ps.total_quantity_sold,
    ps.total_revenue,
    ps.average_selling_price,
    pis.stock_quantity,
    pis.available_quantity,
    pis.stock_status,
    CASE 
        WHEN pis.available_quantity <= pis.reorder_level THEN 'REORDER NEEDED'
        ELSE 'OK'
    END AS action_required
FROM product_sales ps
LEFT JOIN product_inventory_status pis ON ps.product_id = pis.product_id
ORDER BY ps.total_revenue DESC;

-- =====================================================
-- 11. AUDIT QUERY - Track Changes to Specific Order
-- =====================================================

SELECT 
    al.timestamp,
    al.action,
    al.old_values->>'status' AS old_status,
    al.new_values->>'status' AS new_status,
    al.new_values->>'total_amount' AS total_amount,
    u.username AS changed_by_user,
    al.ip_address
FROM audit_schema.audit_logs al
LEFT JOIN user_schema.users u ON al.user_id = u.id
WHERE al.table_name = 'orders'
  AND al.record_id = 1  -- Replace with actual order_id
ORDER BY al.timestamp DESC;

-- =====================================================
-- 12. MATERIALIZED VIEW QUERY - Monthly Sales Summary
-- =====================================================

-- Refresh materialized view first
REFRESH MATERIALIZED VIEW CONCURRENTLY transaction_schema.mv_monthly_sales_summary;

-- Query materialized view
SELECT 
    TO_CHAR(month, 'YYYY-MM') AS month_label,
    total_orders,
    unique_customers,
    total_revenue,
    average_order_value,
    completed_orders,
    cancelled_orders,
    ROUND((completed_orders::DECIMAL / NULLIF(total_orders, 0)) * 100, 2) AS completion_rate
FROM transaction_schema.mv_monthly_sales_summary
ORDER BY month DESC
LIMIT 12;

