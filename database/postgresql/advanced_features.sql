-- =====================================================
-- ADVANCED DATABASE FEATURES
-- Stored Procedures, Functions, Triggers, Views, Transactions
-- =====================================================

-- =====================================================
-- 1. STORED PROCEDURE
-- =====================================================

-- Stored Procedure: Process Order Payment
-- Menghandle proses pembayaran order secara atomic
CREATE OR REPLACE PROCEDURE transaction_schema.process_order_payment(
    p_order_id INTEGER,
    p_payment_method_id INTEGER,
    p_amount DECIMAL,
    p_transaction_id VARCHAR,
    OUT p_result_status VARCHAR,
    OUT p_result_message TEXT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_total DECIMAL(10,2);
    v_order_status VARCHAR(20);
    v_payment_id INTEGER;
BEGIN
    -- Start transaction (implicit dalam stored procedure)
    
    -- Validasi order exists dan status
    SELECT total_amount, status INTO v_order_total, v_order_status
    FROM transaction_schema.orders
    WHERE id = p_order_id;
    
    IF NOT FOUND THEN
        p_result_status := 'ERROR';
        p_result_message := 'Order tidak ditemukan';
        RETURN;
    END IF;
    
    IF v_order_status != 'pending' THEN
        p_result_status := 'ERROR';
        p_result_message := 'Order sudah diproses atau dibatalkan';
        RETURN;
    END IF;
    
    -- Validasi amount
    IF p_amount != v_order_total THEN
        p_result_status := 'ERROR';
        p_result_message := 'Jumlah pembayaran tidak sesuai dengan total order';
        RETURN;
    END IF;
    
    -- Create payment record
    INSERT INTO payment_schema.payments (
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
    ) RETURNING id INTO v_payment_id;
    
    -- Create payment transaction
    INSERT INTO payment_schema.payment_transactions (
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
        jsonb_build_object('transaction_id', p_transaction_id)
    );
    
    -- Update order status
    UPDATE transaction_schema.orders
    SET status = 'paid',
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_order_id;
    
    -- Log status change
    INSERT INTO transaction_schema.order_status_history (
        order_id,
        status,
        notes
    ) VALUES (
        p_order_id,
        'paid',
        'Payment processed via stored procedure'
    );
    
    -- Reserve inventory
    UPDATE product_schema.product_inventory pi
    SET reserved_quantity = reserved_quantity + oi.quantity,
        updated_at = CURRENT_TIMESTAMP
    FROM transaction_schema.order_items oi
    WHERE oi.order_id = p_order_id
      AND pi.product_id = oi.product_id;
    
    p_result_status := 'SUCCESS';
    p_result_message := 'Payment berhasil diproses. Payment ID: ' || v_payment_id;
    
    -- Commit transaction (implicit)
EXCEPTION
    WHEN OTHERS THEN
        p_result_status := 'ERROR';
        p_result_message := 'Error: ' || SQLERRM;
        -- Rollback transaction (implicit)
        RAISE;
END;
$$;

COMMENT ON PROCEDURE transaction_schema.process_order_payment IS 'Process order payment atomically with inventory reservation';

-- =====================================================
-- 2. FUNCTION
-- =====================================================

-- Function: Calculate Order Total
-- Menghitung total order termasuk tax dan shipping
CREATE OR REPLACE FUNCTION transaction_schema.calculate_order_total(
    p_order_id INTEGER
)
RETURNS DECIMAL(10,2)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_subtotal DECIMAL(10,2);
    v_tax_rate DECIMAL(5,4);
    v_tax_amount DECIMAL(10,2);
    v_shipping_amount DECIMAL(10,2);
    v_discount_amount DECIMAL(10,2);
    v_total DECIMAL(10,2);
BEGIN
    -- Calculate subtotal from order items
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM transaction_schema.order_items
    WHERE order_id = p_order_id;
    
    -- Get tax rate from system configuration (default 10%)
    SELECT COALESCE(
        CAST(config_value AS DECIMAL(5,4)),
        0.10
    ) INTO v_tax_rate
    FROM shared_schema.system_configurations
    WHERE config_key = 'tax_rate'
    LIMIT 1;
    
    -- Calculate tax
    v_tax_amount := v_subtotal * v_tax_rate;
    
    -- Get shipping amount from order (if already set)
    SELECT COALESCE(shipping_amount, 0) INTO v_shipping_amount
    FROM transaction_schema.orders
    WHERE id = p_order_id;
    
    -- Get discount amount from order
    SELECT COALESCE(discount_amount, 0) INTO v_discount_amount
    FROM transaction_schema.orders
    WHERE id = p_order_id;
    
    -- Calculate total
    v_total := v_subtotal + v_tax_amount + v_shipping_amount - v_discount_amount;
    
    RETURN GREATEST(v_total, 0); -- Ensure non-negative
END;
$$;

COMMENT ON FUNCTION transaction_schema.calculate_order_total IS 'Calculate total order amount including tax, shipping, and discount';

-- Function: Get Product Availability
-- Mengecek ketersediaan produk untuk order
CREATE OR REPLACE FUNCTION product_schema.get_product_availability(
    p_product_id INTEGER,
    p_quantity INTEGER
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_available_quantity INTEGER;
BEGIN
    SELECT available_quantity INTO v_available_quantity
    FROM product_schema.product_inventory
    WHERE product_id = p_product_id;
    
    IF NOT FOUND THEN
        RETURN FALSE;
    END IF;
    
    RETURN v_available_quantity >= p_quantity;
END;
$$;

COMMENT ON FUNCTION product_schema.get_product_availability IS 'Check if product has sufficient stock for requested quantity';

-- =====================================================
-- 3. TRIGGERS
-- =====================================================

-- Trigger Function: Update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

-- Apply trigger to tables with updated_at column
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON user_schema.users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_user_profiles_updated_at
    BEFORE UPDATE ON user_schema.user_profiles
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_products_updated_at
    BEFORE UPDATE ON product_schema.products
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_orders_updated_at
    BEFORE UPDATE ON transaction_schema.orders
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- Trigger Function: Audit Log for Data Changes
CREATE OR REPLACE FUNCTION audit_schema.log_data_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_old_data JSONB;
    v_new_data JSONB;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_old_data := to_jsonb(OLD);
        INSERT INTO audit_schema.audit_logs (
            table_name,
            schema_name,
            record_id,
            action,
            old_values
        ) VALUES (
            TG_TABLE_NAME,
            TG_TABLE_SCHEMA,
            OLD.id,
            'DELETE',
            v_old_data
        );
        RETURN OLD;
    ELSIF TG_OP = 'UPDATE' THEN
        v_old_data := to_jsonb(OLD);
        v_new_data := to_jsonb(NEW);
        INSERT INTO audit_schema.audit_logs (
            table_name,
            schema_name,
            record_id,
            action,
            old_values,
            new_values
        ) VALUES (
            TG_TABLE_NAME,
            TG_TABLE_SCHEMA,
            NEW.id,
            'UPDATE',
            v_old_data,
            v_new_data
        );
        RETURN NEW;
    ELSIF TG_OP = 'INSERT' THEN
        v_new_data := to_jsonb(NEW);
        INSERT INTO audit_schema.audit_logs (
            table_name,
            schema_name,
            record_id,
            action,
            new_values
        ) VALUES (
            TG_TABLE_NAME,
            TG_TABLE_SCHEMA,
            NEW.id,
            'INSERT',
            v_new_data
        );
        RETURN NEW;
    END IF;
    RETURN NULL;
END;
$$;

-- Apply audit trigger to critical tables
CREATE TRIGGER audit_users_changes
    AFTER INSERT OR UPDATE OR DELETE ON user_schema.users
    FOR EACH ROW
    EXECUTE FUNCTION audit_schema.log_data_changes();

CREATE TRIGGER audit_orders_changes
    AFTER INSERT OR UPDATE OR DELETE ON transaction_schema.orders
    FOR EACH ROW
    EXECUTE FUNCTION audit_schema.log_data_changes();

CREATE TRIGGER audit_payments_changes
    AFTER INSERT OR UPDATE OR DELETE ON payment_schema.payments
    FOR EACH ROW
    EXECUTE FUNCTION audit_schema.log_data_changes();

CREATE TRIGGER audit_products_changes
    AFTER INSERT OR UPDATE OR DELETE ON product_schema.products
    FOR EACH ROW
    EXECUTE FUNCTION audit_schema.log_data_changes();

-- Trigger Function: Update Order Total on Order Items Change
CREATE OR REPLACE FUNCTION transaction_schema.update_order_total()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_subtotal DECIMAL(10,2);
    v_order_id INTEGER;
BEGIN
    -- Determine order_id based on operation
    IF TG_OP = 'DELETE' THEN
        v_order_id := OLD.order_id;
    ELSE
        v_order_id := NEW.order_id;
    END IF;
    
    -- Recalculate subtotal
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM transaction_schema.order_items
    WHERE order_id = v_order_id;
    
    -- Update order subtotal and recalculate total
    UPDATE transaction_schema.orders
    SET subtotal = v_subtotal,
        total_amount = transaction_schema.calculate_order_total(v_order_id),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = v_order_id;
    
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$;

CREATE TRIGGER update_order_total_on_items_change
    AFTER INSERT OR UPDATE OR DELETE ON transaction_schema.order_items
    FOR EACH ROW
    EXECUTE FUNCTION transaction_schema.update_order_total();

-- Trigger Function: Validate Stock Before Order Item Insert
CREATE OR REPLACE FUNCTION transaction_schema.validate_stock_before_order()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_available_quantity INTEGER;
BEGIN
    -- Check product availability
    SELECT available_quantity INTO v_available_quantity
    FROM product_schema.product_inventory
    WHERE product_id = NEW.product_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Product tidak ditemukan atau tidak memiliki inventory';
    END IF;
    
    IF v_available_quantity < NEW.quantity THEN
        RAISE EXCEPTION 'Stock tidak mencukupi. Tersedia: %, Diminta: %', 
            v_available_quantity, NEW.quantity;
    END IF;
    
    -- Reserve inventory
    UPDATE product_schema.product_inventory
    SET reserved_quantity = reserved_quantity + NEW.quantity,
        updated_at = CURRENT_TIMESTAMP
    WHERE product_id = NEW.product_id;
    
    RETURN NEW;
END;
$$;

CREATE TRIGGER validate_stock_before_order_item
    BEFORE INSERT ON transaction_schema.order_items
    FOR EACH ROW
    EXECUTE FUNCTION transaction_schema.validate_stock_before_order();

-- =====================================================
-- 4. VIEWS
-- =====================================================

-- View: Order Summary dengan Detail Customer dan Payment
CREATE OR REPLACE VIEW transaction_schema.v_order_summary AS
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
    up.first_name || ' ' || up.last_name AS customer_name,
    up.phone AS customer_phone,
    p.id AS payment_id,
    p.status AS payment_status,
    p.amount AS payment_amount,
    pm.name AS payment_method,
    COUNT(oi.id) AS item_count,
    SUM(oi.quantity) AS total_items
FROM transaction_schema.orders o
LEFT JOIN user_schema.users u ON o.customer_id = u.id
LEFT JOIN user_schema.user_profiles up ON u.id = up.user_id
LEFT JOIN payment_schema.payments p ON o.id = p.order_id
LEFT JOIN payment_schema.payment_methods pm ON p.payment_method_id = pm.id
LEFT JOIN transaction_schema.order_items oi ON o.id = oi.order_id
GROUP BY 
    o.id, o.order_number, o.order_date, o.status, o.total_amount,
    o.subtotal, o.tax_amount, o.shipping_amount, o.discount_amount,
    u.id, u.username, u.email, up.first_name, up.last_name, up.phone,
    p.id, p.status, p.amount, pm.name;

COMMENT ON VIEW transaction_schema.v_order_summary IS 'Comprehensive order summary with customer and payment details';

-- View: Product Catalog dengan Inventory Status
CREATE OR REPLACE VIEW product_schema.v_product_catalog AS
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
FROM product_schema.products p
LEFT JOIN product_schema.product_categories pc ON p.category_id = pc.id
LEFT JOIN product_schema.product_inventory pi ON p.id = pi.product_id;

COMMENT ON VIEW product_schema.v_product_catalog IS 'Product catalog with real-time inventory status';

-- View: Sales Report per Product
CREATE OR REPLACE VIEW transaction_schema.v_sales_report AS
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
FROM product_schema.products p
INNER JOIN transaction_schema.order_items oi ON p.id = oi.product_id
INNER JOIN transaction_schema.orders o ON oi.order_id = o.id
LEFT JOIN product_schema.product_categories pc ON p.category_id = pc.id
WHERE o.status NOT IN ('cancelled', 'refunded')
GROUP BY p.id, p.name, p.sku, pc.name;

COMMENT ON VIEW transaction_schema.v_sales_report IS 'Sales report aggregated by product';

-- Materialized View: Monthly Sales Summary (untuk performa)
CREATE MATERIALIZED VIEW transaction_schema.mv_monthly_sales_summary AS
SELECT 
    DATE_TRUNC('month', order_date) AS month,
    COUNT(*) AS total_orders,
    COUNT(DISTINCT customer_id) AS unique_customers,
    SUM(total_amount) AS total_revenue,
    AVG(total_amount) AS average_order_value,
    SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END) AS completed_orders,
    SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_orders
FROM transaction_schema.orders
GROUP BY DATE_TRUNC('month', order_date);

CREATE UNIQUE INDEX idx_mv_monthly_sales_month ON transaction_schema.mv_monthly_sales_summary(month);

COMMENT ON MATERIALIZED VIEW transaction_schema.mv_monthly_sales_summary IS 'Pre-aggregated monthly sales summary for performance';

-- =====================================================
-- 5. TRANSACTION EXAMPLES
-- =====================================================

-- Transaction Example: Complete Order Process
-- File terpisah: database/transactions.sql

-- Function untuk refresh materialized view
CREATE OR REPLACE FUNCTION transaction_schema.refresh_monthly_sales_summary()
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY transaction_schema.mv_monthly_sales_summary;
END;
$$;

COMMENT ON FUNCTION transaction_schema.refresh_monthly_sales_summary IS 'Refresh monthly sales summary materialized view';

-- =====================================================
-- 6. CRUD FUNCTIONS - User Management
-- =====================================================

-- Create User
CREATE OR REPLACE FUNCTION user_schema.create_user(
    p_username VARCHAR,
    p_email VARCHAR,
    p_password_hash VARCHAR
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_user_id INTEGER;
BEGIN
    INSERT INTO user_schema.users (username, email, password_hash)
    VALUES (p_username, p_email, p_password_hash)
    RETURNING id INTO v_user_id;
    
    RETURN v_user_id;
END;
$$;

-- Get User
CREATE OR REPLACE FUNCTION user_schema.get_user(p_user_id INTEGER)
RETURNS TABLE (
    id INTEGER,
    username VARCHAR,
    email VARCHAR,
    is_active BOOLEAN,
    created_at TIMESTAMP
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT u.id, u.username, u.email, u.is_active, u.created_at
    FROM user_schema.users u
    WHERE u.id = p_user_id;
END;
$$;

-- Update User
CREATE OR REPLACE FUNCTION user_schema.update_user(
    p_user_id INTEGER,
    p_email VARCHAR DEFAULT NULL,
    p_is_active BOOLEAN DEFAULT NULL
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE user_schema.users
    SET 
        email = COALESCE(p_email, email),
        is_active = COALESCE(p_is_active, is_active),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_user_id;
    
    RETURN FOUND;
END;
$$;

-- Delete User (Soft Delete)
CREATE OR REPLACE FUNCTION user_schema.delete_user(p_user_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE user_schema.users
    SET is_active = FALSE,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_user_id;
    
    RETURN FOUND;
END;
$$;

-- =====================================================
-- 7. CRUD FUNCTIONS - Product Management
-- =====================================================

-- Create Product
CREATE OR REPLACE FUNCTION product_schema.create_product(
    p_name VARCHAR,
    p_slug VARCHAR,
    p_description TEXT,
    p_price DECIMAL,
    p_sku VARCHAR,
    p_category_id INTEGER,
    p_stock_quantity INTEGER DEFAULT 0
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_product_id INTEGER;
BEGIN
    INSERT INTO product_schema.products (
        name, slug, description, price, sku, category_id
    ) VALUES (
        p_name, p_slug, p_description, p_price, p_sku, p_category_id
    ) RETURNING id INTO v_product_id;
    
    INSERT INTO product_schema.product_inventory (
        product_id, stock_quantity
    ) VALUES (
        v_product_id, p_stock_quantity
    );
    
    RETURN v_product_id;
END;
$$;

-- Update Product
CREATE OR REPLACE FUNCTION product_schema.update_product(
    p_product_id INTEGER,
    p_name VARCHAR DEFAULT NULL,
    p_description TEXT DEFAULT NULL,
    p_price DECIMAL DEFAULT NULL,
    p_stock_quantity INTEGER DEFAULT NULL
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE product_schema.products
    SET 
        name = COALESCE(p_name, name),
        description = COALESCE(p_description, description),
        price = COALESCE(p_price, price),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_product_id;
    
    IF p_stock_quantity IS NOT NULL THEN
        UPDATE product_schema.product_inventory
        SET stock_quantity = p_stock_quantity,
            updated_at = CURRENT_TIMESTAMP
        WHERE product_id = p_product_id;
    END IF;
    
    RETURN FOUND;
END;
$$;

-- Delete Product (Soft Delete)
CREATE OR REPLACE FUNCTION product_schema.delete_product(p_product_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE product_schema.products
    SET is_active = FALSE,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_product_id;
    
    RETURN FOUND;
END;
$$;

-- =====================================================
-- 8. CRUD FUNCTIONS - Transaction Management
-- =====================================================

-- Create Order
CREATE OR REPLACE FUNCTION transaction_schema.create_order(
    p_customer_id INTEGER,
    p_shipping_address TEXT,
    p_items JSONB
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_id INTEGER;
    v_order_number VARCHAR(50);
    v_item JSONB;
BEGIN
    v_order_number := 'ORD-' || TO_CHAR(CURRENT_TIMESTAMP, 'YYYYMMDDHH24MISS') || '-' || p_customer_id;
    
    INSERT INTO transaction_schema.orders (
        order_number, customer_id, shipping_address, status, total_amount
    ) VALUES (
        v_order_number, p_customer_id, p_shipping_address, 'pending', 0
    ) RETURNING id INTO v_order_id;
    
    FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
    LOOP
        INSERT INTO transaction_schema.order_items (
            order_id, product_id, quantity, price
        )
        SELECT 
            v_order_id,
            (v_item->>'product_id')::INTEGER,
            (v_item->>'quantity')::INTEGER,
            p.price
        FROM product_schema.products p
        WHERE p.id = (v_item->>'product_id')::INTEGER;
    END LOOP;
    
    RETURN v_order_id;
END;
$$;

-- Get User Orders
CREATE OR REPLACE FUNCTION transaction_schema.get_user_orders(
    p_customer_id INTEGER,
    p_limit INTEGER DEFAULT 10,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
    order_id INTEGER,
    order_number VARCHAR,
    order_date TIMESTAMP,
    total_amount DECIMAL,
    status VARCHAR
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT o.id, o.order_number, o.order_date, o.total_amount, o.status
    FROM transaction_schema.orders o
    WHERE o.customer_id = p_customer_id
    ORDER BY o.order_date DESC
    LIMIT p_limit OFFSET p_offset;
END;
$$;

-- Update Order Status
CREATE OR REPLACE FUNCTION transaction_schema.update_order_status(
    p_order_id INTEGER,
    p_status VARCHAR
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE transaction_schema.orders
    SET status = p_status,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_order_id;
    
    INSERT INTO transaction_schema.order_status_history (
        order_id, status
    ) VALUES (
        p_order_id, p_status
    );
    
    RETURN FOUND;
END;
$$;

