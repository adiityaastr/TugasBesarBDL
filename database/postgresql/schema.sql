-- =====================================================
-- ENTERPRISE DATABASE SCHEMA
-- E-Commerce Platform
-- PostgreSQL 15+
-- =====================================================

-- Drop existing schemas if exists (for development)
DROP SCHEMA IF EXISTS user_schema CASCADE;
DROP SCHEMA IF EXISTS product_schema CASCADE;
DROP SCHEMA IF EXISTS transaction_schema CASCADE;
DROP SCHEMA IF EXISTS logistics_schema CASCADE;
DROP SCHEMA IF EXISTS payment_schema CASCADE;
DROP SCHEMA IF EXISTS audit_schema CASCADE;
DROP SCHEMA IF EXISTS shared_schema CASCADE;

-- Create schemas
CREATE SCHEMA user_schema;
CREATE SCHEMA product_schema;
CREATE SCHEMA transaction_schema;
CREATE SCHEMA logistics_schema;
CREATE SCHEMA payment_schema;
CREATE SCHEMA audit_schema;
CREATE SCHEMA shared_schema;

-- =====================================================
-- SHARED SCHEMA (Reference Data)
-- =====================================================

CREATE TABLE shared_schema.countries (
    id SERIAL PRIMARY KEY,
    code VARCHAR(3) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE shared_schema.provinces (
    id SERIAL PRIMARY KEY,
    country_id INTEGER NOT NULL REFERENCES shared_schema.countries(id),
    name VARCHAR(100) NOT NULL,
    code VARCHAR(10),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE shared_schema.cities (
    id SERIAL PRIMARY KEY,
    province_id INTEGER NOT NULL REFERENCES shared_schema.provinces(id),
    name VARCHAR(100) NOT NULL,
    postal_code VARCHAR(10),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE shared_schema.currencies (
    id SERIAL PRIMARY KEY,
    code VARCHAR(3) UNIQUE NOT NULL,
    name VARCHAR(50) NOT NULL,
    symbol VARCHAR(10),
    exchange_rate DECIMAL(10,4) DEFAULT 1.0000,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE shared_schema.system_configurations (
    id SERIAL PRIMARY KEY,
    config_key VARCHAR(100) UNIQUE NOT NULL,
    config_value TEXT,
    description TEXT,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_by INTEGER
);

-- Indexes for shared schema
CREATE INDEX idx_provinces_country ON shared_schema.provinces(country_id);
CREATE INDEX idx_cities_province ON shared_schema.cities(province_id);

-- =====================================================
-- USER SCHEMA
-- =====================================================

CREATE TABLE user_schema.users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    email_verified BOOLEAN DEFAULT FALSE,
    last_login TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

CREATE TABLE user_schema.user_profiles (
    id SERIAL PRIMARY KEY,
    user_id INTEGER UNIQUE NOT NULL REFERENCES user_schema.users(id) ON DELETE CASCADE,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    phone VARCHAR(20),
    date_of_birth DATE,
    address TEXT,
    city_id INTEGER REFERENCES shared_schema.cities(id),
    postal_code VARCHAR(10),
    gender VARCHAR(10) CHECK (gender IN ('male', 'female', 'other')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE user_schema.user_roles (
    id SERIAL PRIMARY KEY,
    role_name VARCHAR(50) UNIQUE NOT NULL,
    description TEXT,
    permissions JSONB DEFAULT '{}',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE user_schema.user_role_mapping (
    user_id INTEGER NOT NULL REFERENCES user_schema.users(id) ON DELETE CASCADE,
    role_id INTEGER NOT NULL REFERENCES user_schema.user_roles(id) ON DELETE CASCADE,
    assigned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    assigned_by INTEGER REFERENCES user_schema.users(id),
    PRIMARY KEY (user_id, role_id)
);

CREATE TABLE user_schema.user_sessions (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES user_schema.users(id) ON DELETE CASCADE,
    session_token VARCHAR(255) UNIQUE NOT NULL,
    ip_address INET,
    user_agent TEXT,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_expires_future CHECK (expires_at > created_at)
);

-- Indexes for user schema
CREATE INDEX idx_users_email ON user_schema.users(email);
CREATE INDEX idx_users_username ON user_schema.users(username);
CREATE INDEX idx_user_profiles_user ON user_schema.user_profiles(user_id);
CREATE INDEX idx_user_profiles_city ON user_schema.user_profiles(city_id);
CREATE INDEX idx_user_role_mapping_user ON user_schema.user_role_mapping(user_id);
CREATE INDEX idx_user_role_mapping_role ON user_schema.user_role_mapping(role_id);
CREATE INDEX idx_user_sessions_user ON user_schema.user_sessions(user_id);
CREATE INDEX idx_user_sessions_token ON user_schema.user_sessions(session_token);
CREATE INDEX idx_user_sessions_expires ON user_schema.user_sessions(expires_at);

-- =====================================================
-- PRODUCT SCHEMA
-- =====================================================

CREATE TABLE product_schema.product_categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    parent_id INTEGER REFERENCES product_schema.product_categories(id),
    description TEXT,
    image_url VARCHAR(255),
    is_active BOOLEAN DEFAULT TRUE,
    sort_order INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE product_schema.products (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    slug VARCHAR(200) UNIQUE NOT NULL,
    description TEXT,
    short_description VARCHAR(500),
    price DECIMAL(10,2) NOT NULL,
    compare_at_price DECIMAL(10,2),
    sku VARCHAR(50) UNIQUE NOT NULL,
    category_id INTEGER NOT NULL REFERENCES product_schema.product_categories(id),
    weight DECIMAL(8,2),
    dimensions VARCHAR(50),
    is_active BOOLEAN DEFAULT TRUE,
    is_featured BOOLEAN DEFAULT FALSE,
    meta_title VARCHAR(255),
    meta_description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_price_positive CHECK (price > 0),
    CONSTRAINT chk_compare_price CHECK (compare_at_price IS NULL OR compare_at_price > price)
);

CREATE TABLE product_schema.product_inventory (
    id SERIAL PRIMARY KEY,
    product_id INTEGER UNIQUE NOT NULL REFERENCES product_schema.products(id) ON DELETE CASCADE,
    stock_quantity INTEGER NOT NULL DEFAULT 0,
    reserved_quantity INTEGER NOT NULL DEFAULT 0,
    available_quantity INTEGER GENERATED ALWAYS AS (stock_quantity - reserved_quantity) STORED,
    reorder_level INTEGER DEFAULT 10,
    max_stock_level INTEGER,
    last_restocked_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_stock_non_negative CHECK (stock_quantity >= 0),
    CONSTRAINT chk_reserved_non_negative CHECK (reserved_quantity >= 0),
    CONSTRAINT chk_reserved_less_than_stock CHECK (reserved_quantity <= stock_quantity)
);

CREATE TABLE product_schema.product_images (
    id SERIAL PRIMARY KEY,
    product_id INTEGER NOT NULL REFERENCES product_schema.products(id) ON DELETE CASCADE,
    image_url VARCHAR(255) NOT NULL,
    alt_text VARCHAR(255),
    sort_order INTEGER DEFAULT 0,
    is_primary BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE product_schema.product_reviews (
    id SERIAL PRIMARY KEY,
    product_id INTEGER NOT NULL REFERENCES product_schema.products(id) ON DELETE CASCADE,
    user_id INTEGER NOT NULL REFERENCES user_schema.users(id) ON DELETE CASCADE,
    rating INTEGER NOT NULL CHECK (rating >= 1 AND rating <= 5),
    title VARCHAR(200),
    review_text TEXT,
    is_verified_purchase BOOLEAN DEFAULT FALSE,
    is_approved BOOLEAN DEFAULT FALSE,
    helpful_count INTEGER DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(product_id, user_id)
);

-- Indexes for product schema
CREATE INDEX idx_product_categories_parent ON product_schema.product_categories(parent_id);
CREATE INDEX idx_product_categories_slug ON product_schema.product_categories(slug);
CREATE INDEX idx_products_category ON product_schema.products(category_id);
CREATE INDEX idx_products_slug ON product_schema.products(slug);
CREATE INDEX idx_products_sku ON product_schema.products(sku);
CREATE INDEX idx_products_active ON product_schema.products(is_active);
CREATE INDEX idx_products_price ON product_schema.products(price);
CREATE INDEX idx_product_inventory_product ON product_schema.product_inventory(product_id);
CREATE INDEX idx_product_inventory_stock ON product_schema.product_inventory(stock_quantity);
CREATE INDEX idx_product_images_product ON product_schema.product_images(product_id);
CREATE INDEX idx_product_reviews_product ON product_schema.product_reviews(product_id);
CREATE INDEX idx_product_reviews_user ON product_schema.product_reviews(user_id);
CREATE INDEX idx_product_reviews_rating ON product_schema.product_reviews(rating);

-- =====================================================
-- TRANSACTION SCHEMA
-- =====================================================

CREATE TABLE transaction_schema.orders (
    id SERIAL PRIMARY KEY,
    order_number VARCHAR(50) UNIQUE NOT NULL,
    customer_id INTEGER NOT NULL REFERENCES user_schema.users(id),
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    tax_amount DECIMAL(10,2) DEFAULT 0,
    shipping_amount DECIMAL(10,2) DEFAULT 0,
    discount_amount DECIMAL(10,2) DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    shipping_address TEXT NOT NULL,
    billing_address TEXT,
    shipping_city_id INTEGER REFERENCES shared_schema.cities(id),
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_total_amount_positive CHECK (total_amount >= 0),
    CONSTRAINT chk_order_status CHECK (status IN ('pending', 'paid', 'processing', 'shipped', 'delivered', 'cancelled', 'refunded'))
);

CREATE TABLE transaction_schema.order_items (
    id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES transaction_schema.orders(id) ON DELETE CASCADE,
    product_id INTEGER NOT NULL REFERENCES product_schema.products(id),
    quantity INTEGER NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) GENERATED ALWAYS AS (quantity * price) STORED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_quantity_positive CHECK (quantity > 0),
    CONSTRAINT chk_price_positive CHECK (price > 0)
);

CREATE TABLE transaction_schema.shopping_carts (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES user_schema.users(id) ON DELETE CASCADE,
    product_id INTEGER NOT NULL REFERENCES product_schema.products(id) ON DELETE CASCADE,
    quantity INTEGER NOT NULL DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, product_id),
    CONSTRAINT chk_cart_quantity_positive CHECK (quantity > 0)
);

CREATE TABLE transaction_schema.order_status_history (
    id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES transaction_schema.orders(id) ON DELETE CASCADE,
    status VARCHAR(20) NOT NULL,
    notes TEXT,
    changed_by INTEGER REFERENCES user_schema.users(id),
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for transaction schema
CREATE INDEX idx_orders_customer ON transaction_schema.orders(customer_id);
CREATE INDEX idx_orders_order_number ON transaction_schema.orders(order_number);
CREATE INDEX idx_orders_status ON transaction_schema.orders(status);
CREATE INDEX idx_orders_date ON transaction_schema.orders(order_date);
CREATE INDEX idx_orders_city ON transaction_schema.orders(shipping_city_id);
CREATE INDEX idx_order_items_order ON transaction_schema.order_items(order_id);
CREATE INDEX idx_order_items_product ON transaction_schema.order_items(product_id);
CREATE INDEX idx_shopping_carts_user ON transaction_schema.shopping_carts(user_id);
CREATE INDEX idx_shopping_carts_product ON transaction_schema.shopping_carts(product_id);
CREATE INDEX idx_order_status_history_order ON transaction_schema.order_status_history(order_id);
CREATE INDEX idx_order_status_history_status ON transaction_schema.order_status_history(status);

-- =====================================================
-- LOGISTICS SCHEMA
-- =====================================================

CREATE TABLE logistics_schema.warehouses (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    code VARCHAR(20) UNIQUE NOT NULL,
    address TEXT NOT NULL,
    city_id INTEGER REFERENCES shared_schema.cities(id),
    phone VARCHAR(20),
    email VARCHAR(100),
    capacity INTEGER,
    current_capacity INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_capacity CHECK (current_capacity <= capacity OR capacity IS NULL)
);

CREATE TABLE logistics_schema.shipments (
    id SERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL REFERENCES transaction_schema.orders(id),
    warehouse_id INTEGER REFERENCES logistics_schema.warehouses(id),
    tracking_number VARCHAR(100) UNIQUE NOT NULL,
    shipping_method VARCHAR(50),
    carrier VARCHAR(50),
    status VARCHAR(20) NOT NULL DEFAULT 'preparing',
    shipped_at TIMESTAMP,
    estimated_delivery DATE,
    actual_delivery TIMESTAMP,
    shipping_cost DECIMAL(10,2),
    recipient_name VARCHAR(100),
    recipient_phone VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_shipment_status CHECK (status IN ('preparing', 'shipped', 'in_transit', 'out_for_delivery', 'delivered', 'failed', 'returned'))
);

CREATE TABLE logistics_schema.shipment_tracking (
    id SERIAL PRIMARY KEY,
    shipment_id INTEGER NOT NULL REFERENCES logistics_schema.shipments(id) ON DELETE CASCADE,
    status VARCHAR(50) NOT NULL,
    location VARCHAR(200),
    notes TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE logistics_schema.inventory_movements (
    id SERIAL PRIMARY KEY,
    warehouse_id INTEGER NOT NULL REFERENCES logistics_schema.warehouses(id),
    product_id INTEGER NOT NULL REFERENCES product_schema.products(id),
    movement_type VARCHAR(20) NOT NULL,
    quantity INTEGER NOT NULL,
    reference_type VARCHAR(50),
    reference_id INTEGER,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_movement_type CHECK (movement_type IN ('in', 'out', 'transfer', 'adjustment')),
    CONSTRAINT chk_movement_quantity CHECK (quantity != 0)
);

-- Indexes for logistics schema
CREATE INDEX idx_warehouses_city ON logistics_schema.warehouses(city_id);
CREATE INDEX idx_warehouses_code ON logistics_schema.warehouses(code);
CREATE INDEX idx_shipments_order ON logistics_schema.shipments(order_id);
CREATE INDEX idx_shipments_warehouse ON logistics_schema.shipments(warehouse_id);
CREATE INDEX idx_shipments_tracking_number ON logistics_schema.shipments(tracking_number);
CREATE INDEX idx_shipments_status ON logistics_schema.shipments(status);
CREATE INDEX idx_shipment_tracking_shipment ON logistics_schema.shipment_tracking(shipment_id);
CREATE INDEX idx_inventory_movements_warehouse ON logistics_schema.inventory_movements(warehouse_id);
CREATE INDEX idx_inventory_movements_product ON logistics_schema.inventory_movements(product_id);
CREATE INDEX idx_inventory_movements_type ON logistics_schema.inventory_movements(movement_type);

-- =====================================================
-- PAYMENT SCHEMA
-- =====================================================

CREATE TABLE payment_schema.payment_methods (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL,
    type VARCHAR(20) NOT NULL,
    provider VARCHAR(50),
    config JSONB DEFAULT '{}',
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_payment_method_type CHECK (type IN ('credit_card', 'debit_card', 'e_wallet', 'bank_transfer', 'cash_on_delivery'))
);

CREATE TABLE payment_schema.payments (
    id SERIAL PRIMARY KEY,
    order_id INTEGER UNIQUE NOT NULL REFERENCES transaction_schema.orders(id),
    payment_method_id INTEGER REFERENCES payment_schema.payment_methods(id),
    amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    transaction_id VARCHAR(100) UNIQUE,
    gateway_transaction_id VARCHAR(100),
    payment_date TIMESTAMP,
    failure_reason TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_payment_amount_positive CHECK (amount > 0),
    CONSTRAINT chk_payment_status CHECK (status IN ('pending', 'processing', 'completed', 'failed', 'refunded', 'cancelled'))
);

CREATE TABLE payment_schema.payment_transactions (
    id SERIAL PRIMARY KEY,
    payment_id INTEGER NOT NULL REFERENCES payment_schema.payments(id) ON DELETE CASCADE,
    transaction_type VARCHAR(20) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    gateway_response JSONB,
    error_message TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_transaction_type CHECK (transaction_type IN ('charge', 'refund', 'void', 'capture')),
    CONSTRAINT chk_transaction_amount_positive CHECK (amount > 0)
);

CREATE TABLE payment_schema.refunds (
    id SERIAL PRIMARY KEY,
    payment_id INTEGER NOT NULL REFERENCES payment_schema.payments(id),
    amount DECIMAL(10,2) NOT NULL,
    reason TEXT,
    status VARCHAR(20) NOT NULL DEFAULT 'pending',
    processed_at TIMESTAMP,
    processed_by INTEGER REFERENCES user_schema.users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_refund_amount_positive CHECK (amount > 0),
    CONSTRAINT chk_refund_status CHECK (status IN ('pending', 'approved', 'processed', 'rejected'))
);

-- Indexes for payment schema
CREATE INDEX idx_payments_order ON payment_schema.payments(order_id);
CREATE INDEX idx_payments_method ON payment_schema.payments(payment_method_id);
CREATE INDEX idx_payments_status ON payment_schema.payments(status);
CREATE INDEX idx_payments_transaction_id ON payment_schema.payments(transaction_id);
CREATE INDEX idx_payment_transactions_payment ON payment_schema.payment_transactions(payment_id);
CREATE INDEX idx_payment_transactions_type ON payment_schema.payment_transactions(transaction_type);
CREATE INDEX idx_refunds_payment ON payment_schema.refunds(payment_id);
CREATE INDEX idx_refunds_status ON payment_schema.refunds(status);

-- =====================================================
-- AUDIT SCHEMA
-- =====================================================

CREATE TABLE audit_schema.audit_logs (
    id SERIAL PRIMARY KEY,
    table_name VARCHAR(100) NOT NULL,
    schema_name VARCHAR(100) NOT NULL,
    record_id INTEGER,
    action VARCHAR(10) NOT NULL,
    user_id INTEGER,
    old_values JSONB,
    new_values JSONB,
    ip_address INET,
    user_agent TEXT,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_audit_action CHECK (action IN ('INSERT', 'UPDATE', 'DELETE'))
);

CREATE TABLE audit_schema.data_change_logs (
    id SERIAL PRIMARY KEY,
    entity_type VARCHAR(100) NOT NULL,
    entity_id INTEGER NOT NULL,
    field_name VARCHAR(100) NOT NULL,
    old_value TEXT,
    new_value TEXT,
    changed_by INTEGER,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes for audit schema
CREATE INDEX idx_audit_logs_table ON audit_schema.audit_logs(table_name, schema_name);
CREATE INDEX idx_audit_logs_record ON audit_schema.audit_logs(record_id);
CREATE INDEX idx_audit_logs_user ON audit_schema.audit_logs(user_id);
CREATE INDEX idx_audit_logs_timestamp ON audit_schema.audit_logs(timestamp);
CREATE INDEX idx_data_change_logs_entity ON audit_schema.data_change_logs(entity_type, entity_id);
CREATE INDEX idx_data_change_logs_changed_by ON audit_schema.data_change_logs(changed_by);
CREATE INDEX idx_data_change_logs_changed_at ON audit_schema.data_change_logs(changed_at);

-- =====================================================
-- PARTITIONING (Optional - untuk tabel besar)
-- =====================================================

-- Partition orders table by order_date (monthly partitions)
-- Uncomment jika diperlukan untuk production dengan volume tinggi
/*
CREATE TABLE transaction_schema.orders_partitioned (
    LIKE transaction_schema.orders INCLUDING ALL
) PARTITION BY RANGE (order_date);

CREATE TABLE transaction_schema.orders_2024_01 PARTITION OF transaction_schema.orders_partitioned
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
-- Add more partitions as needed
*/

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON SCHEMA user_schema IS 'User management module - handles authentication, authorization, and user profiles';
COMMENT ON SCHEMA product_schema IS 'Product management module - handles product catalog and inventory';
COMMENT ON SCHEMA transaction_schema IS 'Transaction management module - handles orders and shopping carts';
COMMENT ON SCHEMA logistics_schema IS 'Logistics module - handles shipping and warehouse management';
COMMENT ON SCHEMA payment_schema IS 'Payment module - handles payment processing and refunds';
COMMENT ON SCHEMA audit_schema IS 'Audit module - tracks all data changes for compliance';
COMMENT ON SCHEMA shared_schema IS 'Shared reference data used across all modules';

