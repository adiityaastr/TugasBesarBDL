-- =====================================================
-- SEED DATA - Contoh Data untuk Testing
-- =====================================================

-- Insert shared reference data
INSERT INTO shared_schema.countries (code, name) VALUES
('ID', 'Indonesia'),
('US', 'United States'),
('SG', 'Singapore');

INSERT INTO shared_schema.provinces (country_id, name, code) VALUES
(1, 'DKI Jakarta', 'JK'),
(1, 'Jawa Barat', 'JB'),
(1, 'Jawa Tengah', 'JT');

INSERT INTO shared_schema.cities (province_id, name, postal_code) VALUES
(1, 'Jakarta Pusat', '10110'),
(1, 'Jakarta Selatan', '12110'),
(2, 'Bandung', '40100'),
(3, 'Semarang', '50100');

INSERT INTO shared_schema.currencies (code, name, symbol, exchange_rate) VALUES
('IDR', 'Indonesian Rupiah', 'Rp', 1.0000),
('USD', 'US Dollar', '$', 15000.0000),
('SGD', 'Singapore Dollar', 'S$', 11000.0000);

INSERT INTO shared_schema.system_configurations (config_key, config_value, description) VALUES
('tax_rate', '0.10', 'Pajak 10%'),
('shipping_base_cost', '15000', 'Biaya pengiriman dasar'),
('min_order_amount', '50000', 'Minimum order amount');

-- Insert user roles
INSERT INTO user_schema.user_roles (role_name, description, permissions) VALUES
('admin', 'Administrator', '{"all": true}'::jsonb),
('customer', 'Customer', '{"orders": ["create", "read", "update"], "products": ["read"]}'::jsonb),
('merchant', 'Merchant', '{"products": ["create", "read", "update", "delete"], "orders": ["read"]}'::jsonb);

-- Insert sample users
INSERT INTO user_schema.users (username, email, password_hash, is_active) VALUES
('admin', 'admin@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE),
('john_doe', 'john@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE),
('jane_smith', 'jane@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE);

-- Assign roles
INSERT INTO user_schema.user_role_mapping (user_id, role_id) VALUES
(1, 1), -- admin
(2, 2), -- customer
(3, 2); -- customer

-- Insert user profiles
INSERT INTO user_schema.user_profiles (user_id, first_name, last_name, phone, city_id, postal_code) VALUES
(1, 'Admin', 'User', '081234567890', 1, '10110'),
(2, 'John', 'Doe', '081234567891', 1, '10110'),
(3, 'Jane', 'Smith', '081234567892', 2, '12110');

-- Insert product categories
INSERT INTO product_schema.product_categories (name, slug, description, is_active) VALUES
('Elektronik', 'elektronik', 'Produk elektronik', TRUE),
('Fashion', 'fashion', 'Produk fashion', TRUE),
('Makanan & Minuman', 'makanan-minuman', 'Produk makanan dan minuman', TRUE);

-- Insert subcategories
INSERT INTO product_schema.product_categories (name, slug, parent_id, description, is_active) VALUES
('Laptop', 'laptop', 1, 'Laptop dan notebook', TRUE),
('Smartphone', 'smartphone', 1, 'Smartphone dan tablet', TRUE),
('Pakaian Pria', 'pakaian-pria', 2, 'Pakaian untuk pria', TRUE),
('Pakaian Wanita', 'pakaian-wanita', 2, 'Pakaian untuk wanita', TRUE);

-- Insert products
INSERT INTO product_schema.products (name, slug, description, price, sku, category_id, is_active) VALUES
('Laptop ASUS ROG', 'laptop-asus-rog', 'Laptop gaming ASUS ROG dengan spesifikasi tinggi', 15000000, 'LAP-001', 4, TRUE),
('iPhone 15 Pro', 'iphone-15-pro', 'Smartphone Apple iPhone 15 Pro', 20000000, 'PHN-001', 5, TRUE),
('Samsung Galaxy S24', 'samsung-galaxy-s24', 'Smartphone Samsung Galaxy S24', 12000000, 'PHN-002', 5, TRUE),
('Kemeja Formal Pria', 'kemeja-formal-pria', 'Kemeja formal untuk pria', 250000, 'FAS-001', 6, TRUE),
('Dress Wanita', 'dress-wanita', 'Dress cantik untuk wanita', 350000, 'FAS-002', 7, TRUE);

-- Insert product inventory
INSERT INTO product_schema.product_inventory (product_id, stock_quantity, reorder_level) VALUES
(1, 10, 2),
(2, 5, 1),
(3, 8, 2),
(4, 50, 10),
(5, 30, 5);

-- Insert payment methods
INSERT INTO payment_schema.payment_methods (name, type, provider, is_active) VALUES
('Credit Card', 'credit_card', 'Stripe', TRUE),
('Bank Transfer', 'bank_transfer', 'BCA', TRUE),
('E-Wallet', 'e_wallet', 'OVO', TRUE),
('Cash on Delivery', 'cash_on_delivery', NULL, TRUE);

-- Insert sample orders
INSERT INTO transaction_schema.orders (order_number, customer_id, total_amount, subtotal, tax_amount, shipping_amount, status, shipping_address) VALUES
('ORD-20240101120000-2', 2, 20000000, 18181818, 1818182, 0, 'pending', 'Jl. Sudirman No. 123, Jakarta Pusat'),
('ORD-20240101130000-3', 3, 350000, 318182, 31818, 0, 'paid', 'Jl. Thamrin No. 456, Jakarta Selatan');

-- Insert order items
INSERT INTO transaction_schema.order_items (order_id, product_id, quantity, price) VALUES
(1, 2, 1, 20000000), -- iPhone 15 Pro
(2, 5, 1, 350000);   -- Dress Wanita

-- Insert payment records
INSERT INTO payment_schema.payments (order_id, payment_method_id, amount, status, transaction_id) VALUES
(2, 1, 350000, 'completed', 'TXN-20240101130000-3');

-- Insert warehouses
INSERT INTO logistics_schema.warehouses (name, code, address, city_id, capacity, is_active) VALUES
('Gudang Jakarta Pusat', 'WH-JKT-001', 'Jl. Gatot Subroto No. 100', 1, 10000, TRUE),
('Gudang Bandung', 'WH-BDG-001', 'Jl. Soekarno Hatta No. 200', 3, 8000, TRUE);

-- Insert shipments
INSERT INTO logistics_schema.shipments (order_id, warehouse_id, tracking_number, shipping_method, carrier, status) VALUES
(2, 1, 'JNE1234567890', 'REG', 'JNE', 'shipped');

-- Insert shipment tracking
INSERT INTO logistics_schema.shipment_tracking (shipment_id, status, location, notes) VALUES
(1, 'shipped', 'Jakarta Pusat', 'Paket telah dikirim dari gudang'),
(1, 'in_transit', 'Jakarta Selatan', 'Paket sedang dalam perjalanan');

-- Insert product reviews
INSERT INTO product_schema.product_reviews (product_id, user_id, rating, title, review_text, is_verified_purchase, is_approved) VALUES
(2, 2, 5, 'Excellent Phone', 'Very satisfied with this phone. Great camera and performance!', TRUE, TRUE),
(5, 3, 4, 'Nice Dress', 'Good quality dress, fits perfectly!', TRUE, TRUE);

COMMENT ON TABLE shared_schema.countries IS 'Seed data untuk testing';
COMMENT ON TABLE user_schema.users IS 'Sample users untuk testing - password: test123';

