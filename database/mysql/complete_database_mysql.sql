-- =====================================================
-- ENTERPRISE DATABASE - COMPLETE SETUP
-- E-Commerce Platform - MySQL Version
-- MySQL 8.0+
-- =====================================================
-- 
-- File ini berisi SEMUA rancangan database lengkap:
-- 1. Schema Database (CREATE TABLE)
-- 2. Advanced Features (Stored Procedures, Functions, Triggers, Views)
-- 3. Seed Data (Data contoh untuk testing)
--
-- Cara penggunaan:
--   mysql -u root -p < complete_database_mysql.sql
--   atau
--   mysql -u root -p ecommerce_enterprise < complete_database_mysql.sql
--
-- =====================================================

-- =====================================================
-- PART 1: CREATE DATABASE
-- =====================================================

CREATE DATABASE IF NOT EXISTS ecommerce_enterprise;
USE ecommerce_enterprise;

-- =====================================================
-- PART 2: SCHEMA DATABASE (CREATE TABLES)
-- =====================================================

-- =====================================================
-- SHARED SCHEMA (Reference Data)
-- =====================================================

CREATE TABLE shared_countries (
    id INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(3) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE shared_provinces (
    id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    code VARCHAR(10),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (country_id) REFERENCES shared_countries(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE shared_cities (
    id INT AUTO_INCREMENT PRIMARY KEY,
    province_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    postal_code VARCHAR(10),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (province_id) REFERENCES shared_provinces(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE shared_currencies (
    id INT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(3) UNIQUE NOT NULL,
    name VARCHAR(50) NOT NULL,
    symbol VARCHAR(10),
    exchange_rate DECIMAL(10,4) DEFAULT 1.0000,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE shared_system_configurations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    config_key VARCHAR(100) UNIQUE NOT NULL,
    config_value TEXT,
    description TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    updated_by INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Indexes for shared tables
CREATE INDEX idx_provinces_country ON shared_provinces(country_id);
CREATE INDEX idx_cities_province ON shared_cities(province_id);

-- =====================================================
-- USER SCHEMA
-- =====================================================

CREATE TABLE user_users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    email_verified BOOLEAN DEFAULT FALSE,
    last_login TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_email_format CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_user_profiles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT UNIQUE NOT NULL,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    phone VARCHAR(20),
    date_of_birth DATE,
    address TEXT,
    city_id INT,
    postal_code VARCHAR(10),
    gender ENUM('male', 'female', 'other'),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES user_users(id) ON DELETE CASCADE,
    FOREIGN KEY (city_id) REFERENCES shared_cities(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_user_roles (
    id INT AUTO_INCREMENT PRIMARY KEY,
    role_name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    permissions JSON,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_user_role_mapping (
    user_id INT NOT NULL,
    role_id INT NOT NULL,
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    assigned_by INT,
    PRIMARY KEY (user_id, role_id),
    FOREIGN KEY (user_id) REFERENCES user_users(id) ON DELETE CASCADE,
    FOREIGN KEY (role_id) REFERENCES user_user_roles(id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_by) REFERENCES user_users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_user_sessions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    session_token VARCHAR(255) UNIQUE NOT NULL,
    ip_address VARCHAR(45),
    user_agent TEXT,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES user_users(id) ON DELETE CASCADE,
    CONSTRAINT chk_expires_future CHECK (expires_at > created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Indexes for user tables
CREATE INDEX idx_users_email ON user_users(email);
CREATE INDEX idx_users_username ON user_users(username);
CREATE INDEX idx_user_profiles_user ON user_user_profiles(user_id);
CREATE INDEX idx_user_profiles_city ON user_user_profiles(city_id);
CREATE INDEX idx_user_role_mapping_user ON user_user_role_mapping(user_id);
CREATE INDEX idx_user_role_mapping_role ON user_user_role_mapping(role_id);
CREATE INDEX idx_user_sessions_user ON user_user_sessions(user_id);
CREATE INDEX idx_user_sessions_token ON user_user_sessions(session_token);
CREATE INDEX idx_user_sessions_expires ON user_user_sessions(expires_at);

-- =====================================================
-- PRODUCT SCHEMA
-- =====================================================

CREATE TABLE product_product_categories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    parent_id INT,
    description TEXT,
    image_url VARCHAR(255),
    is_active BOOLEAN DEFAULT TRUE,
    sort_order INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (parent_id) REFERENCES product_product_categories(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE product_products (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    slug VARCHAR(200) UNIQUE NOT NULL,
    description TEXT,
    short_description VARCHAR(500),
    price DECIMAL(10,2) NOT NULL,
    compare_at_price DECIMAL(10,2),
    sku VARCHAR(50) UNIQUE NOT NULL,
    category_id INT NOT NULL,
    weight DECIMAL(8,2),
    dimensions VARCHAR(50),
    is_active BOOLEAN DEFAULT TRUE,
    is_featured BOOLEAN DEFAULT FALSE,
    meta_title VARCHAR(255),
    meta_description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES product_product_categories(id) ON DELETE RESTRICT,
    CONSTRAINT chk_price_positive CHECK (price > 0),
    CONSTRAINT chk_compare_price CHECK (compare_at_price IS NULL OR compare_at_price > price)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE product_product_inventory (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT UNIQUE NOT NULL,
    stock_quantity INT NOT NULL DEFAULT 0,
    reserved_quantity INT NOT NULL DEFAULT 0,
    reorder_level INT DEFAULT 10,
    max_stock_level INT,
    last_restocked_at TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES product_products(id) ON DELETE CASCADE,
    CONSTRAINT chk_stock_non_negative CHECK (stock_quantity >= 0),
    CONSTRAINT chk_reserved_non_negative CHECK (reserved_quantity >= 0),
    CONSTRAINT chk_reserved_less_than_stock CHECK (reserved_quantity <= stock_quantity)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Add generated column for available_quantity (MySQL 5.7+)
ALTER TABLE product_product_inventory
ADD COLUMN available_quantity INT GENERATED ALWAYS AS (stock_quantity - reserved_quantity) STORED;

CREATE TABLE product_product_images (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    image_url VARCHAR(255) NOT NULL,
    alt_text VARCHAR(255),
    sort_order INT DEFAULT 0,
    is_primary BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES product_products(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE product_product_reviews (
    id INT AUTO_INCREMENT PRIMARY KEY,
    product_id INT NOT NULL,
    user_id INT NOT NULL,
    rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
    title VARCHAR(200),
    review_text TEXT,
    is_verified_purchase BOOLEAN DEFAULT FALSE,
    is_approved BOOLEAN DEFAULT FALSE,
    helpful_count INT DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES product_products(id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES user_users(id) ON DELETE CASCADE,
    UNIQUE KEY unique_product_user_review (product_id, user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Indexes for product tables
CREATE INDEX idx_product_categories_parent ON product_product_categories(parent_id);
CREATE INDEX idx_product_categories_slug ON product_product_categories(slug);
CREATE INDEX idx_products_category ON product_products(category_id);
CREATE INDEX idx_products_slug ON product_products(slug);
CREATE INDEX idx_products_sku ON product_products(sku);
CREATE INDEX idx_products_active ON product_products(is_active);
CREATE INDEX idx_products_price ON product_products(price);
CREATE INDEX idx_product_inventory_product ON product_product_inventory(product_id);
CREATE INDEX idx_product_inventory_stock ON product_product_inventory(stock_quantity);
CREATE INDEX idx_product_images_product ON product_product_images(product_id);
CREATE INDEX idx_product_reviews_product ON product_product_reviews(product_id);
CREATE INDEX idx_product_reviews_user ON product_product_reviews(user_id);
CREATE INDEX idx_product_reviews_rating ON product_product_reviews(rating);

-- =====================================================
-- TRANSACTION SCHEMA
-- =====================================================

CREATE TABLE transaction_orders (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_number VARCHAR(50) UNIQUE NOT NULL,
    customer_id INT NOT NULL,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    tax_amount DECIMAL(10,2) DEFAULT 0,
    shipping_amount DECIMAL(10,2) DEFAULT 0,
    discount_amount DECIMAL(10,2) DEFAULT 0,
    status ENUM('pending', 'paid', 'processing', 'shipped', 'delivered', 'cancelled', 'refunded') NOT NULL DEFAULT 'pending',
    shipping_address TEXT NOT NULL,
    billing_address TEXT,
    shipping_city_id INT,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES user_users(id) ON DELETE RESTRICT,
    FOREIGN KEY (shipping_city_id) REFERENCES shared_cities(id) ON DELETE SET NULL,
    CONSTRAINT chk_total_amount_positive CHECK (total_amount >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE transaction_order_items (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES transaction_orders(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES product_products(id) ON DELETE RESTRICT,
    CONSTRAINT chk_quantity_positive CHECK (quantity > 0),
    CONSTRAINT chk_price_positive CHECK (price > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Add generated column for subtotal
ALTER TABLE transaction_order_items
ADD COLUMN subtotal DECIMAL(10,2) GENERATED ALWAYS AS (quantity * price) STORED;

CREATE TABLE transaction_shopping_carts (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES user_users(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES product_products(id) ON DELETE CASCADE,
    UNIQUE KEY unique_user_product (user_id, product_id),
    CONSTRAINT chk_cart_quantity_positive CHECK (quantity > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE transaction_order_status_history (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    status VARCHAR(20) NOT NULL,
    notes TEXT,
    changed_by INT,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES transaction_orders(id) ON DELETE CASCADE,
    FOREIGN KEY (changed_by) REFERENCES user_users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Indexes for transaction tables
CREATE INDEX idx_orders_customer ON transaction_orders(customer_id);
CREATE INDEX idx_orders_order_number ON transaction_orders(order_number);
CREATE INDEX idx_orders_status ON transaction_orders(status);
CREATE INDEX idx_orders_date ON transaction_orders(order_date);
CREATE INDEX idx_orders_city ON transaction_orders(shipping_city_id);
CREATE INDEX idx_order_items_order ON transaction_order_items(order_id);
CREATE INDEX idx_order_items_product ON transaction_order_items(product_id);
CREATE INDEX idx_shopping_carts_user ON transaction_shopping_carts(user_id);
CREATE INDEX idx_shopping_carts_product ON transaction_shopping_carts(product_id);
CREATE INDEX idx_order_status_history_order ON transaction_order_status_history(order_id);
CREATE INDEX idx_order_status_history_status ON transaction_order_status_history(status);

-- =====================================================
-- LOGISTICS SCHEMA
-- =====================================================

CREATE TABLE logistics_warehouses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    code VARCHAR(20) UNIQUE NOT NULL,
    address TEXT NOT NULL,
    city_id INT,
    phone VARCHAR(20),
    email VARCHAR(100),
    capacity INT,
    current_capacity INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (city_id) REFERENCES shared_cities(id) ON DELETE SET NULL,
    CONSTRAINT chk_capacity CHECK (current_capacity <= capacity OR capacity IS NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE logistics_shipments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT NOT NULL,
    warehouse_id INT,
    tracking_number VARCHAR(100) UNIQUE NOT NULL,
    shipping_method VARCHAR(50),
    carrier VARCHAR(50),
    status ENUM('preparing', 'shipped', 'in_transit', 'out_for_delivery', 'delivered', 'failed', 'returned') NOT NULL DEFAULT 'preparing',
    shipped_at TIMESTAMP NULL,
    estimated_delivery DATE,
    actual_delivery TIMESTAMP NULL,
    shipping_cost DECIMAL(10,2),
    recipient_name VARCHAR(100),
    recipient_phone VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES transaction_orders(id) ON DELETE RESTRICT,
    FOREIGN KEY (warehouse_id) REFERENCES logistics_warehouses(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE logistics_shipment_tracking (
    id INT AUTO_INCREMENT PRIMARY KEY,
    shipment_id INT NOT NULL,
    status VARCHAR(50) NOT NULL,
    location VARCHAR(200),
    notes TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (shipment_id) REFERENCES logistics_shipments(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE logistics_inventory_movements (
    id INT AUTO_INCREMENT PRIMARY KEY,
    warehouse_id INT NOT NULL,
    product_id INT NOT NULL,
    movement_type ENUM('in', 'out', 'transfer', 'adjustment') NOT NULL,
    quantity INT NOT NULL,
    reference_type VARCHAR(50),
    reference_id INT,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (warehouse_id) REFERENCES logistics_warehouses(id) ON DELETE RESTRICT,
    FOREIGN KEY (product_id) REFERENCES product_products(id) ON DELETE RESTRICT,
    CONSTRAINT chk_movement_quantity CHECK (quantity != 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Indexes for logistics tables
CREATE INDEX idx_warehouses_city ON logistics_warehouses(city_id);
CREATE INDEX idx_warehouses_code ON logistics_warehouses(code);
CREATE INDEX idx_shipments_order ON logistics_shipments(order_id);
CREATE INDEX idx_shipments_warehouse ON logistics_shipments(warehouse_id);
CREATE INDEX idx_shipments_tracking_number ON logistics_shipments(tracking_number);
CREATE INDEX idx_shipments_status ON logistics_shipments(status);
CREATE INDEX idx_shipment_tracking_shipment ON logistics_shipment_tracking(shipment_id);
CREATE INDEX idx_inventory_movements_warehouse ON logistics_inventory_movements(warehouse_id);
CREATE INDEX idx_inventory_movements_product ON logistics_inventory_movements(product_id);
CREATE INDEX idx_inventory_movements_type ON logistics_inventory_movements(movement_type);

-- =====================================================
-- PAYMENT SCHEMA
-- =====================================================

CREATE TABLE payment_payment_methods (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL,
    type ENUM('credit_card', 'debit_card', 'e_wallet', 'bank_transfer', 'cash_on_delivery') NOT NULL,
    provider VARCHAR(50),
    config JSON,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE payment_payments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT UNIQUE NOT NULL,
    payment_method_id INT,
    amount DECIMAL(10,2) NOT NULL,
    status ENUM('pending', 'processing', 'completed', 'failed', 'refunded', 'cancelled') NOT NULL DEFAULT 'pending',
    transaction_id VARCHAR(100) UNIQUE,
    gateway_transaction_id VARCHAR(100),
    payment_date TIMESTAMP NULL,
    failure_reason TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES transaction_orders(id) ON DELETE RESTRICT,
    FOREIGN KEY (payment_method_id) REFERENCES payment_payment_methods(id) ON DELETE SET NULL,
    CONSTRAINT chk_payment_amount_positive CHECK (amount > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE payment_payment_transactions (
    id INT AUTO_INCREMENT PRIMARY KEY,
    payment_id INT NOT NULL,
    transaction_type ENUM('charge', 'refund', 'void', 'capture') NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    gateway_response JSON,
    error_message TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (payment_id) REFERENCES payment_payments(id) ON DELETE CASCADE,
    CONSTRAINT chk_transaction_amount_positive CHECK (amount > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE payment_refunds (
    id INT AUTO_INCREMENT PRIMARY KEY,
    payment_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    reason TEXT,
    status ENUM('pending', 'approved', 'processed', 'rejected') NOT NULL DEFAULT 'pending',
    processed_at TIMESTAMP NULL,
    processed_by INT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (payment_id) REFERENCES payment_payments(id) ON DELETE RESTRICT,
    FOREIGN KEY (processed_by) REFERENCES user_users(id) ON DELETE SET NULL,
    CONSTRAINT chk_refund_amount_positive CHECK (amount > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Indexes for payment tables
CREATE INDEX idx_payments_order ON payment_payments(order_id);
CREATE INDEX idx_payments_method ON payment_payments(payment_method_id);
CREATE INDEX idx_payments_status ON payment_payments(status);
CREATE INDEX idx_payments_transaction_id ON payment_payments(transaction_id);
CREATE INDEX idx_payment_transactions_payment ON payment_payment_transactions(payment_id);
CREATE INDEX idx_payment_transactions_type ON payment_payment_transactions(transaction_type);
CREATE INDEX idx_refunds_payment ON payment_refunds(payment_id);
CREATE INDEX idx_refunds_status ON payment_refunds(status);

-- =====================================================
-- AUDIT SCHEMA
-- =====================================================

CREATE TABLE audit_audit_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    table_name VARCHAR(100) NOT NULL,
    schema_name VARCHAR(100) NOT NULL,
    record_id INT,
    action ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    user_id INT,
    old_values JSON,
    new_values JSON,
    ip_address VARCHAR(45),
    user_agent TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES user_users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE audit_data_change_logs (
    id INT AUTO_INCREMENT PRIMARY KEY,
    entity_type VARCHAR(100) NOT NULL,
    entity_id INT NOT NULL,
    field_name VARCHAR(100) NOT NULL,
    old_value TEXT,
    new_value TEXT,
    changed_by INT,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (changed_by) REFERENCES user_users(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Indexes for audit tables
CREATE INDEX idx_audit_logs_table ON audit_audit_logs(table_name, schema_name);
CREATE INDEX idx_audit_logs_record ON audit_audit_logs(record_id);
CREATE INDEX idx_audit_logs_user ON audit_audit_logs(user_id);
CREATE INDEX idx_audit_logs_timestamp ON audit_audit_logs(timestamp);
CREATE INDEX idx_data_change_logs_entity ON audit_data_change_logs(entity_type, entity_id);
CREATE INDEX idx_data_change_logs_changed_by ON audit_data_change_logs(changed_by);
CREATE INDEX idx_data_change_logs_changed_at ON audit_data_change_logs(changed_at);

-- =====================================================
-- PART 3: ADVANCED DATABASE FEATURES
-- =====================================================
-- Stored Procedures, Functions, Triggers, Views, CRUD Functions
-- =====================================================

DELIMITER //

-- =====================================================
-- 1. STORED PROCEDURE
-- =====================================================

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

-- =====================================================
-- 2. FUNCTIONS
-- =====================================================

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

-- =====================================================
-- 3. TRIGGERS
-- =====================================================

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

-- =====================================================
-- PART 4: SEED DATA (Data Contoh untuk Testing)
-- =====================================================

-- Insert shared reference data
INSERT INTO shared_countries (code, name) VALUES
('ID', 'Indonesia'),
('US', 'United States'),
('SG', 'Singapore');

INSERT INTO shared_provinces (country_id, name, code) VALUES
(1, 'DKI Jakarta', 'JK'),
(1, 'Jawa Barat', 'JB'),
(1, 'Jawa Tengah', 'JT');

INSERT INTO shared_cities (province_id, name, postal_code) VALUES
(1, 'Jakarta Pusat', '10110'),
(1, 'Jakarta Selatan', '12110'),
(2, 'Bandung', '40100'),
(3, 'Semarang', '50100');

INSERT INTO shared_currencies (code, name, symbol, exchange_rate) VALUES
('IDR', 'Indonesian Rupiah', 'Rp', 1.0000),
('USD', 'US Dollar', '$', 15000.0000),
('SGD', 'Singapore Dollar', 'S$', 11000.0000);

INSERT INTO shared_system_configurations (config_key, config_value, description) VALUES
('tax_rate', '0.10', 'Pajak 10%'),
('shipping_base_cost', '15000', 'Biaya pengiriman dasar'),
('min_order_amount', '50000', 'Minimum order amount');

-- Insert user roles
INSERT INTO user_user_roles (role_name, description, permissions) VALUES
('admin', 'Administrator', JSON_OBJECT('all', TRUE)),
('customer', 'Customer', JSON_OBJECT('orders', JSON_ARRAY('create', 'read', 'update'), 'products', JSON_ARRAY('read'))),
('merchant', 'Merchant', JSON_OBJECT('products', JSON_ARRAY('create', 'read', 'update', 'delete'), 'orders', JSON_ARRAY('read')));

-- Insert sample users
INSERT INTO user_users (username, email, password_hash, is_active) VALUES
('admin', 'admin@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE),
('john_doe', 'john@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE),
('jane_smith', 'jane@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE);

-- Assign roles
INSERT INTO user_user_role_mapping (user_id, role_id) VALUES
(1, 1), -- admin
(2, 2), -- customer
(3, 2); -- customer

-- Insert user profiles
INSERT INTO user_user_profiles (user_id, first_name, last_name, phone, city_id, postal_code) VALUES
(1, 'Admin', 'User', '081234567890', 1, '10110'),
(2, 'John', 'Doe', '081234567891', 1, '10110'),
(3, 'Jane', 'Smith', '081234567892', 2, '12110');

-- Insert product categories
INSERT INTO product_product_categories (name, slug, description, is_active) VALUES
('Elektronik', 'elektronik', 'Produk elektronik', TRUE),
('Fashion', 'fashion', 'Produk fashion', TRUE),
('Makanan & Minuman', 'makanan-minuman', 'Produk makanan dan minuman', TRUE);

-- Insert subcategories
INSERT INTO product_product_categories (name, slug, parent_id, description, is_active) VALUES
('Laptop', 'laptop', 1, 'Laptop dan notebook', TRUE),
('Smartphone', 'smartphone', 1, 'Smartphone dan tablet', TRUE),
('Pakaian Pria', 'pakaian-pria', 2, 'Pakaian untuk pria', TRUE),
('Pakaian Wanita', 'pakaian-wanita', 2, 'Pakaian untuk wanita', TRUE);

-- Insert products
INSERT INTO product_products (name, slug, description, price, sku, category_id, is_active) VALUES
('Laptop ASUS ROG', 'laptop-asus-rog', 'Laptop gaming ASUS ROG dengan spesifikasi tinggi', 15000000, 'LAP-001', 4, TRUE),
('iPhone 15 Pro', 'iphone-15-pro', 'Smartphone Apple iPhone 15 Pro', 20000000, 'PHN-001', 5, TRUE),
('Samsung Galaxy S24', 'samsung-galaxy-s24', 'Smartphone Samsung Galaxy S24', 12000000, 'PHN-002', 5, TRUE),
('Kemeja Formal Pria', 'kemeja-formal-pria', 'Kemeja formal untuk pria', 250000, 'FAS-001', 6, TRUE),
('Dress Wanita', 'dress-wanita', 'Dress cantik untuk wanita', 350000, 'FAS-002', 7, TRUE);

-- Insert product inventory
INSERT INTO product_product_inventory (product_id, stock_quantity, reorder_level) VALUES
(1, 10, 2),
(2, 5, 1),
(3, 8, 2),
(4, 50, 10),
(5, 30, 5);

-- Insert payment methods
INSERT INTO payment_payment_methods (name, type, provider, is_active) VALUES
('Credit Card', 'credit_card', 'Stripe', TRUE),
('Bank Transfer', 'bank_transfer', 'BCA', TRUE),
('E-Wallet', 'e_wallet', 'OVO', TRUE),
('Cash on Delivery', 'cash_on_delivery', NULL, TRUE);

-- Insert sample orders
INSERT INTO transaction_orders (order_number, customer_id, total_amount, subtotal, tax_amount, shipping_amount, status, shipping_address) VALUES
('ORD-20240101120000-2', 2, 20000000, 18181818, 1818182, 0, 'pending', 'Jl. Sudirman No. 123, Jakarta Pusat'),
('ORD-20240101130000-3', 3, 350000, 318182, 31818, 0, 'paid', 'Jl. Thamrin No. 456, Jakarta Selatan');

-- Insert order items
INSERT INTO transaction_order_items (order_id, product_id, quantity, price) VALUES
(1, 2, 1, 20000000), -- iPhone 15 Pro
(2, 5, 1, 350000);   -- Dress Wanita

-- Insert payment records
INSERT INTO payment_payments (order_id, payment_method_id, amount, status, transaction_id) VALUES
(2, 1, 350000, 'completed', 'TXN-20240101130000-3');

-- Insert warehouses
INSERT INTO logistics_warehouses (name, code, address, city_id, capacity, is_active) VALUES
('Gudang Jakarta Pusat', 'WH-JKT-001', 'Jl. Gatot Subroto No. 100', 1, 10000, TRUE),
('Gudang Bandung', 'WH-BDG-001', 'Jl. Soekarno Hatta No. 200', 3, 8000, TRUE);

-- Insert shipments
INSERT INTO logistics_shipments (order_id, warehouse_id, tracking_number, shipping_method, carrier, status) VALUES
(2, 1, 'JNE1234567890', 'REG', 'JNE', 'shipped');

-- Insert shipment tracking
INSERT INTO logistics_shipment_tracking (shipment_id, status, location, notes) VALUES
(1, 'shipped', 'Jakarta Pusat', 'Paket telah dikirim dari gudang'),
(1, 'in_transit', 'Jakarta Selatan', 'Paket sedang dalam perjalanan');

-- Insert product reviews
INSERT INTO product_product_reviews (product_id, user_id, rating, title, review_text, is_verified_purchase, is_approved) VALUES
(2, 2, 5, 'Excellent Phone', 'Very satisfied with this phone. Great camera and performance!', TRUE, TRUE),
(5, 3, 4, 'Nice Dress', 'Good quality dress, fits perfectly!', TRUE, TRUE);

-- =====================================================
-- END OF COMPLETE DATABASE SETUP
-- =====================================================
-- 
-- Database sudah lengkap dengan:
-- ✅ 20+ Tables dengan relasi lengkap
-- ✅ 45+ Indexes untuk optimasi
-- ✅ 1 Stored Procedure (process_order_payment)
-- ✅ 2 Functions (calculate_order_total, get_product_availability)
-- ✅ 5+ Triggers (audit logging, stock validation, order total update)
-- ✅ 3 Views (order_summary, product_catalog, sales_report)
-- ✅ CRUD Functions untuk User, Product, Transaction
-- ✅ Seed Data untuk testing
--
-- Selanjutnya:
-- 1. Test dengan: testing/test_functions_mysql.sql
-- 2. Setup Laravel API: cd laravel-api && php artisan migrate
-- 3. Test API dengan Postman: postman/postman_collection.json
--
-- =====================================================
