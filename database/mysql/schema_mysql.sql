-- =====================================================
-- ENTERPRISE DATABASE SCHEMA - MySQL VERSION
-- E-Commerce Platform
-- MySQL 8.0+
-- =====================================================

-- Create database
CREATE DATABASE IF NOT EXISTS ecommerce_enterprise;
USE ecommerce_enterprise;

-- =====================================================
-- SHARED SCHEMA (Reference Data)
-- MySQL tidak menggunakan schema seperti PostgreSQL
-- Kita akan menggunakan prefix nama tabel untuk grouping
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

