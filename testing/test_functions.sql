-- =====================================================
-- TESTING DATABASE FUNCTIONS & CRUD OPERATIONS
-- Script untuk menguji semua fungsi database
-- =====================================================

-- =====================================================
-- 1. TEST USER MANAGEMENT FUNCTIONS
-- =====================================================

\echo '=== TESTING USER MANAGEMENT ==='

-- Test 1.1: Create User
\echo 'Test 1.1: Create User'
SELECT user_schema.create_user(
    'testuser1',
    'testuser1@example.com',
    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq'  -- password: test123
) AS new_user_id;

-- Test 1.2: Get User
\echo 'Test 1.2: Get User'
SELECT * FROM user_schema.get_user(1);

-- Test 1.3: Update User
\echo 'Test 1.3: Update User'
SELECT user_schema.update_user(
    1,
    'updated@example.com',
    TRUE
) AS update_result;

-- Verify update
SELECT id, username, email, is_active FROM user_schema.users WHERE id = 1;

-- Test 1.4: Delete User (Soft Delete)
\echo 'Test 1.4: Delete User (Soft Delete)'
SELECT user_schema.delete_user(1) AS delete_result;

-- Verify delete
SELECT id, username, email, is_active FROM user_schema.users WHERE id = 1;

-- =====================================================
-- 2. TEST PRODUCT MANAGEMENT FUNCTIONS
-- =====================================================

\echo '=== TESTING PRODUCT MANAGEMENT ==='

-- Test 2.1: Create Product
\echo 'Test 2.1: Create Product'
SELECT product_schema.create_product(
    'Test Product',
    'test-product',
    'This is a test product description',
    150000,
    'TEST-SKU-001',
    1,  -- category_id
    50  -- stock_quantity
) AS new_product_id;

-- Verify product created
SELECT p.id, p.name, p.price, pi.stock_quantity
FROM product_schema.products p
LEFT JOIN product_schema.product_inventory pi ON p.id = pi.product_id
WHERE p.sku = 'TEST-SKU-001';

-- Test 2.2: Get Products (using view)
\echo 'Test 2.2: Get Products using View'
SELECT 
    product_id,
    name,
    price,
    stock_quantity,
    available_quantity,
    stock_status
FROM product_schema.v_product_catalog
WHERE is_active = TRUE
LIMIT 5;

-- Test 2.3: Update Product
\echo 'Test 2.3: Update Product'
SELECT product_schema.update_product(
    1,  -- product_id
    'Updated Product Name',
    'Updated description',
    175000,
    75  -- new stock_quantity
) AS update_result;

-- Verify update
SELECT p.id, p.name, p.price, pi.stock_quantity
FROM product_schema.products p
LEFT JOIN product_schema.product_inventory pi ON p.id = pi.product_id
WHERE p.id = 1;

-- Test 2.4: Delete Product (Soft Delete)
\echo 'Test 2.4: Delete Product'
SELECT product_schema.delete_product(1) AS delete_result;

-- Verify delete
SELECT id, name, is_active FROM product_schema.products WHERE id = 1;

-- =====================================================
-- 3. TEST TRANSACTION MANAGEMENT FUNCTIONS
-- =====================================================

\echo '=== TESTING TRANSACTION MANAGEMENT ==='

-- Test 3.1: Create Order
\echo 'Test 3.1: Create Order'
SELECT transaction_schema.create_order(
    2,  -- customer_id
    'Jl. Test No. 123, Jakarta Pusat',  -- shipping_address
    '[
        {"product_id": 1, "quantity": 2},
        {"product_id": 2, "quantity": 1}
    ]'::jsonb  -- items
) AS new_order_id;

-- Verify order created
SELECT 
    o.id,
    o.order_number,
    o.customer_id,
    o.total_amount,
    o.status,
    COUNT(oi.id) AS item_count
FROM transaction_schema.orders o
LEFT JOIN transaction_schema.order_items oi ON o.id = oi.order_id
WHERE o.id = (SELECT MAX(id) FROM transaction_schema.orders)
GROUP BY o.id, o.order_number, o.customer_id, o.total_amount, o.status;

-- Test 3.2: Get User Orders
\echo 'Test 3.2: Get User Orders'
SELECT * FROM transaction_schema.get_user_orders(2, 10, 0);

-- Test 3.3: Get Order Summary (using view)
\echo 'Test 3.3: Get Order Summary using View'
SELECT 
    order_id,
    order_number,
    customer_name,
    total_amount,
    order_status,
    payment_status,
    item_count
FROM transaction_schema.v_order_summary
WHERE customer_id = 2
ORDER BY order_date DESC
LIMIT 5;

-- Test 3.4: Update Order Status
\echo 'Test 3.4: Update Order Status'
SELECT transaction_schema.update_order_status(
    (SELECT MAX(id) FROM transaction_schema.orders),
    'paid'
) AS update_result;

-- Verify status update
SELECT id, order_number, status 
FROM transaction_schema.orders 
WHERE id = (SELECT MAX(id) FROM transaction_schema.orders);

-- Check status history
SELECT order_id, status, changed_at
FROM transaction_schema.order_status_history
WHERE order_id = (SELECT MAX(id) FROM transaction_schema.orders)
ORDER BY changed_at DESC;

-- =====================================================
-- 4. TEST STORED PROCEDURE - PROCESS ORDER PAYMENT
-- =====================================================

\echo '=== TESTING STORED PROCEDURE ==='

-- First, create a pending order
DO $$
DECLARE
    v_order_id INTEGER;
BEGIN
    SELECT transaction_schema.create_order(
        2,
        'Jl. Payment Test No. 456',
        '[{"product_id": 1, "quantity": 1}]'::jsonb
    ) INTO v_order_id;
    
    RAISE NOTICE 'Created order ID: %', v_order_id;
END $$;

-- Test 4.1: Process Order Payment
\echo 'Test 4.1: Process Order Payment'
DO $$
DECLARE
    v_order_id INTEGER;
    v_order_total DECIMAL;
    v_result_status VARCHAR;
    v_result_message TEXT;
BEGIN
    -- Get latest order
    SELECT id, total_amount INTO v_order_id, v_order_total
    FROM transaction_schema.orders
    WHERE status = 'pending'
    ORDER BY id DESC
    LIMIT 1;
    
    RAISE NOTICE 'Processing payment for order ID: %, Amount: %', v_order_id, v_order_total;
    
    -- Call stored procedure
    CALL transaction_schema.process_order_payment(
        v_order_id,
        1,  -- payment_method_id
        v_order_total,
        'TXN-TEST-' || v_order_id,
        v_result_status,
        v_result_message
    );
    
    RAISE NOTICE 'Result Status: %', v_result_status;
    RAISE NOTICE 'Result Message: %', v_result_message;
END $$;

-- Verify payment processed
SELECT 
    o.id,
    o.order_number,
    o.status AS order_status,
    p.status AS payment_status,
    p.amount AS payment_amount,
    p.transaction_id
FROM transaction_schema.orders o
LEFT JOIN payment_schema.payments p ON o.id = p.order_id
WHERE o.id = (SELECT MAX(id) FROM transaction_schema.orders);

-- =====================================================
-- 5. TEST FUNCTIONS - CALCULATE ORDER TOTAL
-- =====================================================

\echo '=== TESTING CALCULATE ORDER TOTAL FUNCTION ==='

-- Test 5.1: Calculate Order Total
\echo 'Test 5.1: Calculate Order Total'
SELECT 
    o.id AS order_id,
    o.order_number,
    o.subtotal,
    o.tax_amount,
    o.shipping_amount,
    o.discount_amount,
    o.total_amount AS current_total,
    transaction_schema.calculate_order_total(o.id) AS calculated_total
FROM transaction_schema.orders o
WHERE o.id = (SELECT MAX(id) FROM transaction_schema.orders);

-- =====================================================
-- 6. TEST FUNCTIONS - PRODUCT AVAILABILITY
-- =====================================================

\echo '=== TESTING PRODUCT AVAILABILITY FUNCTION ==='

-- Test 6.1: Check Product Availability
\echo 'Test 6.1: Check Product Availability'
SELECT 
    p.id AS product_id,
    p.name,
    pi.stock_quantity,
    pi.available_quantity,
    product_schema.get_product_availability(p.id, 5) AS can_order_5,
    product_schema.get_product_availability(p.id, 100) AS can_order_100
FROM product_schema.products p
LEFT JOIN product_schema.product_inventory pi ON p.id = pi.product_id
WHERE p.is_active = TRUE
LIMIT 5;

-- =====================================================
-- 7. TEST VIEWS
-- =====================================================

\echo '=== TESTING VIEWS ==='

-- Test 7.1: Product Catalog View
\echo 'Test 7.1: Product Catalog View'
SELECT 
    product_id,
    name,
    price,
    category_name,
    stock_quantity,
    available_quantity,
    stock_status
FROM product_schema.v_product_catalog
WHERE is_active = TRUE
LIMIT 10;

-- Test 7.2: Order Summary View
\echo 'Test 7.2: Order Summary View'
SELECT 
    order_id,
    order_number,
    customer_name,
    total_amount,
    order_status,
    payment_status,
    item_count
FROM transaction_schema.v_order_summary
ORDER BY order_date DESC
LIMIT 10;

-- Test 7.3: Sales Report View
\echo 'Test 7.3: Sales Report View'
SELECT 
    product_id,
    product_name,
    total_orders,
    total_quantity_sold,
    total_revenue,
    average_price
FROM transaction_schema.v_sales_report
ORDER BY total_revenue DESC
LIMIT 10;

-- Test 7.4: Materialized View
\echo 'Test 7.4: Monthly Sales Summary (Materialized View)'
-- Refresh first
SELECT transaction_schema.refresh_monthly_sales_summary();

-- Query materialized view
SELECT 
    TO_CHAR(month, 'YYYY-MM') AS month_label,
    total_orders,
    unique_customers,
    total_revenue,
    average_order_value,
    completed_orders
FROM transaction_schema.mv_monthly_sales_summary
ORDER BY month DESC
LIMIT 12;

-- =====================================================
-- 8. TEST JOIN QUERIES
-- =====================================================

\echo '=== TESTING JOIN QUERIES ==='

-- Test 8.1: Order dengan Customer dan Payment
\echo 'Test 8.1: Order dengan Customer dan Payment'
SELECT 
    o.id AS order_id,
    o.order_number,
    o.order_date,
    o.total_amount,
    o.status AS order_status,
    u.username AS customer_username,
    u.email AS customer_email,
    p.status AS payment_status,
    p.amount AS payment_amount,
    pm.name AS payment_method
FROM transaction_schema.orders o
JOIN user_schema.users u ON o.customer_id = u.id
LEFT JOIN payment_schema.payments p ON o.id = p.order_id
LEFT JOIN payment_schema.payment_methods pm ON p.payment_method_id = pm.id
ORDER BY o.order_date DESC
LIMIT 5;

-- Test 8.2: Order Items dengan Product Details
\echo 'Test 8.2: Order Items dengan Product Details'
SELECT 
    oi.id AS item_id,
    o.order_number,
    p.name AS product_name,
    p.sku,
    oi.quantity,
    oi.price AS unit_price,
    oi.subtotal AS item_total
FROM transaction_schema.order_items oi
JOIN transaction_schema.orders o ON oi.order_id = o.id
JOIN product_schema.products p ON oi.product_id = p.id
ORDER BY oi.id DESC
LIMIT 10;

-- =====================================================
-- 9. TEST SUBQUERY
-- =====================================================

\echo '=== TESTING SUBQUERY ==='

-- Test 9.1: Products dengan Average Rating
\echo 'Test 9.1: Products dengan Average Rating'
SELECT 
    p.id,
    p.name,
    p.price,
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
WHERE p.is_active = TRUE
ORDER BY average_rating DESC NULLS LAST
LIMIT 10;

-- =====================================================
-- 10. TEST AUDIT LOGS
-- =====================================================

\echo '=== TESTING AUDIT LOGS ==='

-- Test 10.1: View Recent Audit Logs
\echo 'Test 10.1: View Recent Audit Logs'
SELECT 
    timestamp,
    table_name,
    schema_name,
    action,
    record_id,
    user_id
FROM audit_schema.audit_logs
ORDER BY timestamp DESC
LIMIT 20;

-- Test 10.2: Audit Logs untuk Orders
\echo 'Test 10.2: Audit Logs untuk Orders'
SELECT 
    timestamp,
    action,
    old_values->>'status' AS old_status,
    new_values->>'status' AS new_status,
    new_values->>'total_amount' AS total_amount
FROM audit_schema.audit_logs
WHERE table_name = 'orders'
  AND schema_name = 'transaction_schema'
ORDER BY timestamp DESC
LIMIT 10;

-- =====================================================
-- 11. TEST TRANSACTION - ORDER CANCELLATION
-- =====================================================

\echo '=== TESTING TRANSACTION - ORDER CANCELLATION ==='

-- Test 11.1: Cancel Order
\echo 'Test 11.1: Cancel Order'
DO $$
DECLARE
    v_order_id INTEGER;
BEGIN
    -- Get a pending order
    SELECT id INTO v_order_id
    FROM transaction_schema.orders
    WHERE status = 'pending'
    ORDER BY id DESC
    LIMIT 1;
    
    IF v_order_id IS NOT NULL THEN
        RAISE NOTICE 'Cancelling order ID: %', v_order_id;
        PERFORM transaction_schema.cancel_order(v_order_id, 'Test cancellation');
        RAISE NOTICE 'Order cancelled successfully';
    ELSE
        RAISE NOTICE 'No pending order found';
    END IF;
END $$;

-- Verify cancellation
SELECT 
    id,
    order_number,
    status,
    updated_at
FROM transaction_schema.orders
WHERE status = 'cancelled'
ORDER BY updated_at DESC
LIMIT 5;

-- =====================================================
-- 12. TEST ERROR HANDLING
-- =====================================================

\echo '=== TESTING ERROR HANDLING ==='

-- Test 12.1: Create Order dengan Stock Tidak Cukup
\echo 'Test 12.1: Create Order dengan Stock Tidak Cukup (Should Fail)'
DO $$
DECLARE
    v_result INTEGER;
BEGIN
    BEGIN
        -- Try to order more than available stock
        SELECT transaction_schema.create_order(
            2,
            'Test Address',
            '[{"product_id": 1, "quantity": 10000}]'::jsonb  -- Very large quantity
        ) INTO v_result;
        
        RAISE NOTICE 'Order created (unexpected): %', v_result;
    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE 'Error caught (expected): %', SQLERRM;
    END;
END $$;

-- =====================================================
-- SUMMARY
-- =====================================================

\echo '=== TEST SUMMARY ==='
\echo 'All tests completed!'
\echo ''
\echo 'To view results, check:'
\echo '1. User functions: SELECT * FROM user_schema.users;'
\echo '2. Product functions: SELECT * FROM product_schema.v_product_catalog;'
\echo '3. Order functions: SELECT * FROM transaction_schema.v_order_summary;'
\echo '4. Audit logs: SELECT * FROM audit_schema.audit_logs ORDER BY timestamp DESC LIMIT 20;'

