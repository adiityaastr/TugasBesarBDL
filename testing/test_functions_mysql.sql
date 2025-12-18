-- =====================================================
-- TESTING DATABASE FUNCTIONS & CRUD OPERATIONS - MySQL VERSION
-- Script untuk menguji semua fungsi database
-- =====================================================

USE ecommerce_enterprise;

-- =====================================================
-- 1. TEST USER MANAGEMENT FUNCTIONS
-- =====================================================

SELECT '=== TESTING USER MANAGEMENT ===' AS test_section;

-- Test 1.1: Create User
SELECT 'Test 1.1: Create User' AS test_name;
SELECT user_create_user(
    'testuser1',
    'testuser1@example.com',
    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq'
) AS new_user_id;

-- Test 1.2: Get User
SELECT 'Test 1.2: Get User' AS test_name;
CALL user_get_user(1);

-- Test 1.3: Update User
SELECT 'Test 1.3: Update User' AS test_name;
CALL user_update_user(1, 'updated@example.com', TRUE);

-- Verify update
SELECT id, username, email, is_active FROM user_users WHERE id = 1;

-- Test 1.4: Delete User (Soft Delete)
SELECT 'Test 1.4: Delete User (Soft Delete)' AS test_name;
CALL user_delete_user(1);

-- Verify delete
SELECT id, username, email, is_active FROM user_users WHERE id = 1;

-- =====================================================
-- 2. TEST PRODUCT MANAGEMENT FUNCTIONS
-- =====================================================

SELECT '=== TESTING PRODUCT MANAGEMENT ===' AS test_section;

-- Test 2.1: Create Product
SELECT 'Test 2.1: Create Product' AS test_name;
SELECT product_create_product(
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
FROM product_products p
LEFT JOIN product_product_inventory pi ON p.id = pi.product_id
WHERE p.sku = 'TEST-SKU-001';

-- Test 2.2: Get Products (using view)
SELECT 'Test 2.2: Get Products using View' AS test_name;
SELECT 
    product_id,
    name,
    price,
    stock_quantity,
    available_quantity,
    stock_status
FROM product_v_product_catalog
WHERE is_active = TRUE
LIMIT 5;

-- Test 2.3: Update Product
SELECT 'Test 2.3: Update Product' AS test_name;
CALL product_update_product(1, 'Updated Product Name', 'Updated description', 175000, 75);

-- Verify update
SELECT p.id, p.name, p.price, pi.stock_quantity
FROM product_products p
LEFT JOIN product_product_inventory pi ON p.id = pi.product_id
WHERE p.id = 1;

-- Test 2.4: Delete Product (Soft Delete)
SELECT 'Test 2.4: Delete Product' AS test_name;
CALL product_delete_product(1);

-- Verify delete
SELECT id, name, is_active FROM product_products WHERE id = 1;

-- =====================================================
-- 3. TEST TRANSACTION MANAGEMENT FUNCTIONS
-- =====================================================

SELECT '=== TESTING TRANSACTION MANAGEMENT ===' AS test_section;

-- Test 3.1: Create Order
SELECT 'Test 3.1: Create Order' AS test_name;
SELECT transaction_create_order(
    2,  -- customer_id
    'Jl. Test No. 123, Jakarta Pusat',  -- shipping_address
    JSON_ARRAY(
        JSON_OBJECT('product_id', 1, 'quantity', 2),
        JSON_OBJECT('product_id', 2, 'quantity', 1)
    )
) AS new_order_id;

-- Verify order created
SELECT 
    o.id,
    o.order_number,
    o.customer_id,
    o.total_amount,
    o.status,
    COUNT(oi.id) AS item_count
FROM transaction_orders o
LEFT JOIN transaction_order_items oi ON o.id = oi.order_id
WHERE o.id = (SELECT MAX(id) FROM transaction_orders)
GROUP BY o.id, o.order_number, o.customer_id, o.total_amount, o.status;

-- Test 3.2: Get User Orders
SELECT 'Test 3.2: Get User Orders' AS test_name;
CALL transaction_get_user_orders(2, 10, 0);

-- Test 3.3: Get Order Summary (using view)
SELECT 'Test 3.3: Get Order Summary using View' AS test_name;
SELECT 
    order_id,
    order_number,
    customer_name,
    total_amount,
    order_status,
    payment_status,
    item_count
FROM transaction_v_order_summary
WHERE customer_id = 2
ORDER BY order_date DESC
LIMIT 5;

-- Test 3.4: Update Order Status
SELECT 'Test 3.4: Update Order Status' AS test_name;
CALL transaction_update_order_status(
    (SELECT MAX(id) FROM transaction_orders),
    'paid'
);

-- Verify status update
SELECT id, order_number, status 
FROM transaction_orders 
WHERE id = (SELECT MAX(id) FROM transaction_orders);

-- Check status history
SELECT order_id, status, changed_at
FROM transaction_order_status_history
WHERE order_id = (SELECT MAX(id) FROM transaction_orders)
ORDER BY changed_at DESC;

-- =====================================================
-- 4. TEST STORED PROCEDURE - PROCESS ORDER PAYMENT
-- =====================================================

SELECT '=== TESTING STORED PROCEDURE ===' AS test_section;

-- First, create a pending order
SET @v_order_id = transaction_create_order(
    2,
    'Jl. Payment Test No. 456',
    JSON_ARRAY(JSON_OBJECT('product_id', 1, 'quantity', 1))
);

SELECT CONCAT('Created order ID: ', @v_order_id) AS info;

-- Test 4.1: Process Order Payment
SELECT 'Test 4.1: Process Order Payment' AS test_name;
SET @v_order_total = (SELECT total_amount FROM transaction_orders WHERE id = @v_order_id);

CALL transaction_process_order_payment(
    @v_order_id,
    1,  -- payment_method_id
    @v_order_total,
    CONCAT('TXN-TEST-', @v_order_id),
    @result_status,
    @result_message
);

SELECT @result_status AS result_status, @result_message AS result_message;

-- Verify payment processed
SELECT 
    o.id,
    o.order_number,
    o.status AS order_status,
    p.status AS payment_status,
    p.amount AS payment_amount,
    p.transaction_id
FROM transaction_orders o
LEFT JOIN payment_payments p ON o.id = p.order_id
WHERE o.id = @v_order_id;

-- =====================================================
-- 5. TEST FUNCTIONS - CALCULATE ORDER TOTAL
-- =====================================================

SELECT '=== TESTING CALCULATE ORDER TOTAL FUNCTION ===' AS test_section;

SELECT 'Test 5.1: Calculate Order Total' AS test_name;
SELECT 
    o.id AS order_id,
    o.order_number,
    o.subtotal,
    o.tax_amount,
    o.shipping_amount,
    o.discount_amount,
    o.total_amount AS current_total,
    transaction_calculate_order_total(o.id) AS calculated_total
FROM transaction_orders o
WHERE o.id = (SELECT MAX(id) FROM transaction_orders);

-- =====================================================
-- 6. TEST FUNCTIONS - PRODUCT AVAILABILITY
-- =====================================================

SELECT '=== TESTING PRODUCT AVAILABILITY FUNCTION ===' AS test_section;

SELECT 'Test 6.1: Check Product Availability' AS test_name;
SELECT 
    p.id AS product_id,
    p.name,
    pi.stock_quantity,
    pi.available_quantity,
    product_get_product_availability(p.id, 5) AS can_order_5,
    product_get_product_availability(p.id, 100) AS can_order_100
FROM product_products p
LEFT JOIN product_product_inventory pi ON p.id = pi.product_id
WHERE p.is_active = TRUE
LIMIT 5;

-- =====================================================
-- 7. TEST VIEWS
-- =====================================================

SELECT '=== TESTING VIEWS ===' AS test_section;

-- Test 7.1: Product Catalog View
SELECT 'Test 7.1: Product Catalog View' AS test_name;
SELECT 
    product_id,
    name,
    price,
    category_name,
    stock_quantity,
    available_quantity,
    stock_status
FROM product_v_product_catalog
WHERE is_active = TRUE
LIMIT 10;

-- Test 7.2: Order Summary View
SELECT 'Test 7.2: Order Summary View' AS test_name;
SELECT 
    order_id,
    order_number,
    customer_name,
    total_amount,
    order_status,
    payment_status,
    item_count
FROM transaction_v_order_summary
ORDER BY order_date DESC
LIMIT 10;

-- Test 7.3: Sales Report View
SELECT 'Test 7.3: Sales Report View' AS test_name;
SELECT 
    product_id,
    product_name,
    total_orders,
    total_quantity_sold,
    total_revenue,
    average_price
FROM transaction_v_sales_report
ORDER BY total_revenue DESC
LIMIT 10;

-- =====================================================
-- 8. TEST JOIN QUERIES
-- =====================================================

SELECT '=== TESTING JOIN QUERIES ===' AS test_section;

-- Test 8.1: Order dengan Customer dan Payment
SELECT 'Test 8.1: Order dengan Customer dan Payment' AS test_name;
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
FROM transaction_orders o
JOIN user_users u ON o.customer_id = u.id
LEFT JOIN payment_payments p ON o.id = p.order_id
LEFT JOIN payment_payment_methods pm ON p.payment_method_id = pm.id
ORDER BY o.order_date DESC
LIMIT 5;

-- Test 8.2: Order Items dengan Product Details
SELECT 'Test 8.2: Order Items dengan Product Details' AS test_name;
SELECT 
    oi.id AS item_id,
    o.order_number,
    p.name AS product_name,
    p.sku,
    oi.quantity,
    oi.price AS unit_price,
    oi.subtotal AS item_total
FROM transaction_order_items oi
JOIN transaction_orders o ON oi.order_id = o.id
JOIN product_products p ON oi.product_id = p.id
ORDER BY oi.id DESC
LIMIT 10;

-- =====================================================
-- 9. TEST SUBQUERY
-- =====================================================

SELECT '=== TESTING SUBQUERY ===' AS test_section;

-- Test 9.1: Products dengan Average Rating
SELECT 'Test 9.1: Products dengan Average Rating' AS test_name;
SELECT 
    p.id,
    p.name,
    p.price,
    (
        SELECT AVG(rating)
        FROM product_product_reviews pr
        WHERE pr.product_id = p.id
          AND pr.is_approved = TRUE
    ) AS average_rating,
    (
        SELECT COUNT(*)
        FROM product_product_reviews pr
        WHERE pr.product_id = p.id
          AND pr.is_approved = TRUE
    ) AS review_count
FROM product_products p
WHERE p.is_active = TRUE
ORDER BY average_rating DESC
LIMIT 10;

-- =====================================================
-- 10. TEST AUDIT LOGS
-- =====================================================

SELECT '=== TESTING AUDIT LOGS ===' AS test_section;

-- Test 10.1: View Recent Audit Logs
SELECT 'Test 10.1: View Recent Audit Logs' AS test_name;
SELECT 
    timestamp,
    table_name,
    schema_name,
    action,
    record_id,
    user_id
FROM audit_audit_logs
ORDER BY timestamp DESC
LIMIT 20;

-- Test 10.2: Audit Logs untuk Orders
SELECT 'Test 10.2: Audit Logs untuk Orders' AS test_name;
SELECT 
    timestamp,
    action,
    JSON_UNQUOTE(JSON_EXTRACT(old_values, '$.status')) AS old_status,
    JSON_UNQUOTE(JSON_EXTRACT(new_values, '$.status')) AS new_status,
    JSON_UNQUOTE(JSON_EXTRACT(new_values, '$.total_amount')) AS total_amount
FROM audit_audit_logs
WHERE table_name = 'orders'
  AND schema_name = 'transaction'
ORDER BY timestamp DESC
LIMIT 10;

-- =====================================================
-- SUMMARY
-- =====================================================

SELECT '=== TEST SUMMARY ===' AS summary;
SELECT 'All tests completed!' AS status;
SELECT 'To view results, check:' AS info;
SELECT '1. User functions: SELECT * FROM user_users;' AS check_1;
SELECT '2. Product functions: SELECT * FROM product_v_product_catalog;' AS check_2;
SELECT '3. Order functions: SELECT * FROM transaction_v_order_summary;' AS check_3;
SELECT '4. Audit logs: SELECT * FROM audit_audit_logs ORDER BY timestamp DESC LIMIT 20;' AS check_4;

