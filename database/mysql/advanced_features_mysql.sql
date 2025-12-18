-- =====================================================
-- ADVANCED DATABASE FEATURES - MySQL VERSION
-- Stored Procedures, Functions, Triggers, Views, Transactions
-- MySQL 8.0+
-- =====================================================

USE ecommerce_enterprise;

-- =====================================================
-- 1. STORED PROCEDURE
-- =====================================================

DELIMITER //

-- Stored Procedure: Process Order Payment
CREATE PROCEDURE transaction_process_order_payment(
    IN p_order_id INT,
    IN p_payment_method_id INT,
    IN p_amount DECIMAL(10,2),
    IN p_transaction_id VARCHAR(100),
    OUT p_result_status VARCHAR(20),
    OUT p_result_message TEXT
)
BEGIN
    DECLARE v_order_total DECIMAL(10,2);
    DECLARE v_order_status VARCHAR(20);
    DECLARE v_payment_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_result_status = 'ERROR';
        SET p_result_message = CONCAT('Error: ', SQLERRM);
    END;
    
    START TRANSACTION;
    
    -- Validasi order exists dan status
    SELECT total_amount, status INTO v_order_total, v_order_status
    FROM transaction_orders
    WHERE id = p_order_id;
    
    IF v_order_total IS NULL THEN
        SET p_result_status = 'ERROR';
        SET p_result_message = 'Order tidak ditemukan';
        ROLLBACK;
        LEAVE proc_label;
    END IF;
    
    IF v_order_status != 'pending' THEN
        SET p_result_status = 'ERROR';
        SET p_result_message = 'Order sudah diproses atau dibatalkan';
        ROLLBACK;
        LEAVE proc_label;
    END IF;
    
    -- Validasi amount
    IF p_amount != v_order_total THEN
        SET p_result_status = 'ERROR';
        SET p_result_message = 'Jumlah pembayaran tidak sesuai dengan total order';
        ROLLBACK;
        LEAVE proc_label;
    END IF;
    
    -- Create payment record
    INSERT INTO payment_payments (
        order_id,
        payment_method_id,
        amount,
        status,
        transaction_id
    ) VALUES (
        p_order_id,
        p_payment_method_id,
        p_amount,
        'processing',
        p_transaction_id
    );
    
    SET v_payment_id = LAST_INSERT_ID();
    
    -- Create payment transaction
    INSERT INTO payment_payment_transactions (
        payment_id,
        transaction_type,
        amount,
        status,
        gateway_response
    ) VALUES (
        v_payment_id,
        'charge',
        p_amount,
        'processing',
        JSON_OBJECT('transaction_id', p_transaction_id)
    );
    
    -- Update order status
    UPDATE transaction_orders
    SET status = 'paid',
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_order_id;
    
    -- Log status change
    INSERT INTO transaction_order_status_history (
        order_id,
        status,
        notes
    ) VALUES (
        p_order_id,
        'paid',
        'Payment processed via stored procedure'
    );
    
    -- Reserve inventory
    UPDATE product_product_inventory pi
    INNER JOIN transaction_order_items oi ON pi.product_id = oi.product_id
    SET pi.reserved_quantity = pi.reserved_quantity + oi.quantity,
        pi.updated_at = CURRENT_TIMESTAMP
    WHERE oi.order_id = p_order_id;
    
    SET p_result_status = 'SUCCESS';
    SET p_result_message = CONCAT('Payment berhasil diproses. Payment ID: ', v_payment_id);
    
    COMMIT;
    
    proc_label: BEGIN END;
END //

DELIMITER ;

-- =====================================================
-- 2. FUNCTION
-- =====================================================

DELIMITER //

-- Function: Calculate Order Total
CREATE FUNCTION transaction_calculate_order_total(p_order_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_tax_rate DECIMAL(5,4);
    DECLARE v_tax_amount DECIMAL(10,2);
    DECLARE v_shipping_amount DECIMAL(10,2);
    DECLARE v_discount_amount DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);
    
    -- Calculate subtotal from order items
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM transaction_order_items
    WHERE order_id = p_order_id;
    
    -- Get tax rate from system configuration (default 10%)
    SELECT COALESCE(
        CAST(config_value AS DECIMAL(5,4)),
        0.10
    ) INTO v_tax_rate
    FROM shared_system_configurations
    WHERE config_key = 'tax_rate'
    LIMIT 1;
    
    -- Calculate tax
    SET v_tax_amount = v_subtotal * v_tax_rate;
    
    -- Get shipping amount from order (if already set)
    SELECT COALESCE(shipping_amount, 0) INTO v_shipping_amount
    FROM transaction_orders
    WHERE id = p_order_id;
    
    -- Get discount amount from order
    SELECT COALESCE(discount_amount, 0) INTO v_discount_amount
    FROM transaction_orders
    WHERE id = p_order_id;
    
    -- Calculate total
    SET v_total = v_subtotal + v_tax_amount + v_shipping_amount - v_discount_amount;
    
    RETURN GREATEST(v_total, 0);
END //

-- Function: Get Product Availability
CREATE FUNCTION product_get_product_availability(
    p_product_id INT,
    p_quantity INT
)
RETURNS BOOLEAN
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_available_quantity INT;
    
    SELECT available_quantity INTO v_available_quantity
    FROM product_product_inventory
    WHERE product_id = p_product_id;
    
    IF v_available_quantity IS NULL THEN
        RETURN FALSE;
    END IF;
    
    RETURN v_available_quantity >= p_quantity;
END //

DELIMITER ;

-- =====================================================
-- 3. TRIGGERS
-- =====================================================

DELIMITER //

-- Trigger: Update Order Total on Order Items Change
CREATE TRIGGER transaction_update_order_total_after_insert
AFTER INSERT ON transaction_order_items
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_order_id INT;
    
    SET v_order_id = NEW.order_id;
    
    -- Recalculate subtotal
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM transaction_order_items
    WHERE order_id = v_order_id;
    
    -- Update order subtotal and recalculate total
    UPDATE transaction_orders
    SET subtotal = v_subtotal,
        total_amount = transaction_calculate_order_total(v_order_id),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = v_order_id;
END //

CREATE TRIGGER transaction_update_order_total_after_update
AFTER UPDATE ON transaction_order_items
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_order_id INT;
    
    SET v_order_id = NEW.order_id;
    
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM transaction_order_items
    WHERE order_id = v_order_id;
    
    UPDATE transaction_orders
    SET subtotal = v_subtotal,
        total_amount = transaction_calculate_order_total(v_order_id),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = v_order_id;
END //

CREATE TRIGGER transaction_update_order_total_after_delete
AFTER DELETE ON transaction_order_items
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_order_id INT;
    
    SET v_order_id = OLD.order_id;
    
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM transaction_order_items
    WHERE order_id = v_order_id;
    
    UPDATE transaction_orders
    SET subtotal = v_subtotal,
        total_amount = transaction_calculate_order_total(v_order_id),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = v_order_id;
END //

-- Trigger: Validate Stock Before Order Item Insert
CREATE TRIGGER transaction_validate_stock_before_order_item
BEFORE INSERT ON transaction_order_items
FOR EACH ROW
BEGIN
    DECLARE v_available_quantity INT;
    
    -- Check product availability
    SELECT available_quantity INTO v_available_quantity
    FROM product_product_inventory
    WHERE product_id = NEW.product_id;
    
    IF v_available_quantity IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product tidak ditemukan atau tidak memiliki inventory';
    END IF;
    
    IF v_available_quantity < NEW.quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = CONCAT('Stock tidak mencukupi. Tersedia: ', v_available_quantity, ', Diminta: ', NEW.quantity);
    END IF;
    
    -- Reserve inventory
    UPDATE product_product_inventory
    SET reserved_quantity = reserved_quantity + NEW.quantity,
        updated_at = CURRENT_TIMESTAMP
    WHERE product_id = NEW.product_id;
END //

-- Trigger: Audit Log for Data Changes
CREATE TRIGGER audit_users_changes_insert
AFTER INSERT ON user_users
FOR EACH ROW
BEGIN
    INSERT INTO audit_audit_logs (
        table_name,
        schema_name,
        record_id,
        action,
        new_values
    ) VALUES (
        'users',
        'user',
        NEW.id,
        'INSERT',
        JSON_OBJECT(
            'id', NEW.id,
            'username', NEW.username,
            'email', NEW.email,
            'is_active', NEW.is_active
        )
    );
END //

CREATE TRIGGER audit_users_changes_update
AFTER UPDATE ON user_users
FOR EACH ROW
BEGIN
    INSERT INTO audit_audit_logs (
        table_name,
        schema_name,
        record_id,
        action,
        old_values,
        new_values
    ) VALUES (
        'users',
        'user',
        NEW.id,
        'UPDATE',
        JSON_OBJECT(
            'id', OLD.id,
            'username', OLD.username,
            'email', OLD.email,
            'is_active', OLD.is_active
        ),
        JSON_OBJECT(
            'id', NEW.id,
            'username', NEW.username,
            'email', NEW.email,
            'is_active', NEW.is_active
        )
    );
END //

CREATE TRIGGER audit_users_changes_delete
AFTER DELETE ON user_users
FOR EACH ROW
BEGIN
    INSERT INTO audit_audit_logs (
        table_name,
        schema_name,
        record_id,
        action,
        old_values
    ) VALUES (
        'users',
        'user',
        OLD.id,
        'DELETE',
        JSON_OBJECT(
            'id', OLD.id,
            'username', OLD.username,
            'email', OLD.email
        )
    );
END //

DELIMITER ;

-- =====================================================
-- 4. VIEWS
-- =====================================================

-- View: Order Summary dengan Detail Customer dan Payment
CREATE OR REPLACE VIEW transaction_v_order_summary AS
SELECT 
    o.id AS order_id,
    o.order_number,
    o.order_date,
    o.status AS order_status,
    o.total_amount,
    o.subtotal,
    o.tax_amount,
    o.shipping_amount,
    o.discount_amount,
    u.id AS customer_id,
    u.username,
    u.email,
    CONCAT(COALESCE(up.first_name, ''), ' ', COALESCE(up.last_name, '')) AS customer_name,
    up.phone AS customer_phone,
    p.id AS payment_id,
    p.status AS payment_status,
    p.amount AS payment_amount,
    pm.name AS payment_method,
    COUNT(oi.id) AS item_count,
    SUM(oi.quantity) AS total_items
FROM transaction_orders o
LEFT JOIN user_users u ON o.customer_id = u.id
LEFT JOIN user_user_profiles up ON u.id = up.user_id
LEFT JOIN payment_payments p ON o.id = p.order_id
LEFT JOIN payment_payment_methods pm ON p.payment_method_id = pm.id
LEFT JOIN transaction_order_items oi ON o.id = oi.order_id
GROUP BY 
    o.id, o.order_number, o.order_date, o.status, o.total_amount,
    o.subtotal, o.tax_amount, o.shipping_amount, o.discount_amount,
    u.id, u.username, u.email, up.first_name, up.last_name, up.phone,
    p.id, p.status, p.amount, pm.name;

-- View: Product Catalog dengan Inventory Status
CREATE OR REPLACE VIEW product_v_product_catalog AS
SELECT 
    p.id AS product_id,
    p.name,
    p.slug,
    p.description,
    p.price,
    p.compare_at_price,
    p.sku,
    pc.name AS category_name,
    pc.slug AS category_slug,
    pi.stock_quantity,
    pi.reserved_quantity,
    pi.available_quantity,
    pi.reorder_level,
    CASE 
        WHEN pi.available_quantity = 0 THEN 'out_of_stock'
        WHEN pi.available_quantity <= pi.reorder_level THEN 'low_stock'
        ELSE 'in_stock'
    END AS stock_status,
    p.is_active,
    p.is_featured,
    p.created_at,
    p.updated_at
FROM product_products p
LEFT JOIN product_product_categories pc ON p.category_id = pc.id
LEFT JOIN product_product_inventory pi ON p.id = pi.product_id;

-- View: Sales Report per Product
CREATE OR REPLACE VIEW transaction_v_sales_report AS
SELECT 
    p.id AS product_id,
    p.name AS product_name,
    p.sku,
    pc.name AS category_name,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    SUM(oi.quantity) AS total_quantity_sold,
    SUM(oi.subtotal) AS total_revenue,
    AVG(oi.price) AS average_price,
    MIN(o.order_date) AS first_sale_date,
    MAX(o.order_date) AS last_sale_date
FROM product_products p
INNER JOIN transaction_order_items oi ON p.id = oi.product_id
INNER JOIN transaction_orders o ON oi.order_id = o.id
LEFT JOIN product_product_categories pc ON p.category_id = pc.id
WHERE o.status NOT IN ('cancelled', 'refunded')
GROUP BY p.id, p.name, p.sku, pc.name;

-- =====================================================
-- 5. CRUD FUNCTIONS
-- =====================================================

DELIMITER //

-- User Management Functions
CREATE FUNCTION user_create_user(
    p_username VARCHAR(50),
    p_email VARCHAR(100),
    p_password_hash VARCHAR(255)
)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_user_id INT;
    
    INSERT INTO user_users (username, email, password_hash)
    VALUES (p_username, p_email, p_password_hash);
    
    SET v_user_id = LAST_INSERT_ID();
    RETURN v_user_id;
END //

-- Note: MySQL functions tidak bisa return table, jadi kita buat stored procedure untuk get
CREATE PROCEDURE user_get_user(IN p_user_id INT)
BEGIN
    SELECT id, username, email, is_active, created_at
    FROM user_users
    WHERE id = p_user_id;
END //

CREATE PROCEDURE user_update_user(
    IN p_user_id INT,
    IN p_email VARCHAR(100),
    IN p_is_active BOOLEAN
)
BEGIN
    UPDATE user_users
    SET 
        email = COALESCE(p_email, email),
        is_active = COALESCE(p_is_active, is_active),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_user_id;
END //

CREATE PROCEDURE user_delete_user(IN p_user_id INT)
BEGIN
    UPDATE user_users
    SET is_active = FALSE,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_user_id;
END //

-- Product Management Functions
CREATE FUNCTION product_create_product(
    p_name VARCHAR(200),
    p_slug VARCHAR(200),
    p_description TEXT,
    p_price DECIMAL(10,2),
    p_sku VARCHAR(50),
    p_category_id INT,
    p_stock_quantity INT
)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_product_id INT;
    
    INSERT INTO product_products (
        name, slug, description, price, sku, category_id
    ) VALUES (
        p_name, p_slug, p_description, p_price, p_sku, p_category_id
    );
    
    SET v_product_id = LAST_INSERT_ID();
    
    INSERT INTO product_product_inventory (
        product_id, stock_quantity
    ) VALUES (
        v_product_id, p_stock_quantity
    );
    
    RETURN v_product_id;
END //

CREATE PROCEDURE product_update_product(
    IN p_product_id INT,
    IN p_name VARCHAR(200),
    IN p_description TEXT,
    IN p_price DECIMAL(10,2),
    IN p_stock_quantity INT
)
BEGIN
    UPDATE product_products
    SET 
        name = COALESCE(p_name, name),
        description = COALESCE(p_description, description),
        price = COALESCE(p_price, price),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_product_id;
    
    IF p_stock_quantity IS NOT NULL THEN
        UPDATE product_product_inventory
        SET stock_quantity = p_stock_quantity,
            updated_at = CURRENT_TIMESTAMP
        WHERE product_id = p_product_id;
    END IF;
END //

CREATE PROCEDURE product_delete_product(IN p_product_id INT)
BEGIN
    UPDATE product_products
    SET is_active = FALSE,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_product_id;
END //

-- Transaction Management Functions
CREATE FUNCTION transaction_create_order(
    p_customer_id INT,
    p_shipping_address TEXT,
    p_items JSON
)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_order_id INT;
    DECLARE v_order_number VARCHAR(50);
    DECLARE v_item_count INT;
    DECLARE i INT DEFAULT 0;
    DECLARE v_product_id INT;
    DECLARE v_quantity INT;
    DECLARE v_price DECIMAL(10,2);
    
    SET v_order_number = CONCAT('ORD-', DATE_FORMAT(NOW(), '%Y%m%d%H%i%s'), '-', p_customer_id);
    
    INSERT INTO transaction_orders (
        order_number, customer_id, shipping_address, status, total_amount, subtotal
    ) VALUES (
        v_order_number, p_customer_id, p_shipping_address, 'pending', 0, 0
    );
    
    SET v_order_id = LAST_INSERT_ID();
    
    -- Parse JSON and insert order items
    SET v_item_count = JSON_LENGTH(p_items);
    
    WHILE i < v_item_count DO
        SET v_product_id = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', i, '].product_id')));
        SET v_quantity = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', i, '].quantity')));
        
        SELECT price INTO v_price
        FROM product_products
        WHERE id = v_product_id;
        
        INSERT INTO transaction_order_items (
            order_id, product_id, quantity, price
        ) VALUES (
            v_order_id, v_product_id, v_quantity, v_price
        );
        
        SET i = i + 1;
    END WHILE;
    
    RETURN v_order_id;
END //

CREATE PROCEDURE transaction_get_user_orders(
    IN p_customer_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT id AS order_id, order_number, order_date, total_amount, status
    FROM transaction_orders
    WHERE customer_id = p_customer_id
    ORDER BY order_date DESC
    LIMIT p_limit OFFSET p_offset;
END //

CREATE PROCEDURE transaction_update_order_status(
    IN p_order_id INT,
    IN p_status VARCHAR(20)
)
BEGIN
    UPDATE transaction_orders
    SET status = p_status,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_order_id;
    
    INSERT INTO transaction_order_status_history (
        order_id, status
    ) VALUES (
        p_order_id, p_status
    );
END //

DELIMITER ;

