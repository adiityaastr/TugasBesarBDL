# Integrasi Database dengan Aplikasi

## 1. Overview

Database dirancang untuk dapat diintegrasikan dengan berbagai aplikasi melalui:
- **Views** untuk data access layer
- **Functions & Stored Procedures** untuk business logic
- **API Design** untuk REST API endpoints (dokumentasi)
- **Database Functions** yang dapat dipanggil dari aplikasi apapun

## 2. CRUD Operations melalui Database Functions

### 2.1 User Management CRUD

#### Create User
```sql
-- Function untuk create user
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

-- Usage
SELECT user_schema.create_user('newuser', 'user@example.com', 'hashed_password');
```

#### Read User
```sql
-- View untuk read user
SELECT * FROM user_schema.users WHERE id = 1;

-- Atau dengan function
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
```

#### Update User
```sql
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
```

#### Delete User (Soft Delete)
```sql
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
```

### 2.2 Product Management CRUD

#### Create Product
```sql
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
    -- Insert product
    INSERT INTO product_schema.products (
        name, slug, description, price, sku, category_id
    ) VALUES (
        p_name, p_slug, p_description, p_price, p_sku, p_category_id
    ) RETURNING id INTO v_product_id;
    
    -- Create inventory record
    INSERT INTO product_schema.product_inventory (
        product_id, stock_quantity
    ) VALUES (
        v_product_id, p_stock_quantity
    );
    
    RETURN v_product_id;
END;
$$;
```

#### Read Products
```sql
-- Gunakan view yang sudah ada
SELECT * FROM product_schema.v_product_catalog
WHERE is_active = TRUE
ORDER BY name;

-- Atau dengan filter
SELECT * FROM product_schema.v_product_catalog
WHERE category_name = 'Elektronik'
  AND price BETWEEN 10000 AND 1000000
ORDER BY price ASC;
```

#### Update Product
```sql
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
    -- Update product
    UPDATE product_schema.products
    SET 
        name = COALESCE(p_name, name),
        description = COALESCE(p_description, description),
        price = COALESCE(p_price, price),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_product_id;
    
    -- Update inventory if provided
    IF p_stock_quantity IS NOT NULL THEN
        UPDATE product_schema.product_inventory
        SET stock_quantity = p_stock_quantity,
            updated_at = CURRENT_TIMESTAMP
        WHERE product_id = p_product_id;
    END IF;
    
    RETURN FOUND;
END;
$$;
```

#### Delete Product (Soft Delete)
```sql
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
```

### 2.3 Transaction Management CRUD

#### Create Order
```sql
-- Sudah ada stored procedure: process_order_payment
-- Atau function untuk create order saja
CREATE OR REPLACE FUNCTION transaction_schema.create_order(
    p_customer_id INTEGER,
    p_shipping_address TEXT,
    p_items JSONB  -- Format: [{"product_id": 1, "quantity": 2}, ...]
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_id INTEGER;
    v_order_number VARCHAR(50);
    v_item JSONB;
    v_total DECIMAL(10,2) := 0;
BEGIN
    -- Generate order number
    v_order_number := 'ORD-' || TO_CHAR(CURRENT_TIMESTAMP, 'YYYYMMDDHH24MISS') || '-' || p_customer_id;
    
    -- Create order
    INSERT INTO transaction_schema.orders (
        order_number, customer_id, shipping_address, status, total_amount
    ) VALUES (
        v_order_number, p_customer_id, p_shipping_address, 'pending', 0
    ) RETURNING id INTO v_order_id;
    
    -- Add order items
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
        
        -- Total akan dihitung oleh trigger
    END LOOP;
    
    -- Recalculate total
    SELECT total_amount INTO v_total
    FROM transaction_schema.orders
    WHERE id = v_order_id;
    
    RETURN v_order_id;
END;
$$;

-- Usage
SELECT transaction_schema.create_order(
    1,
    'Jl. Sudirman No. 123',
    '[{"product_id": 1, "quantity": 2}, {"product_id": 2, "quantity": 1}]'::jsonb
);
```

#### Read Orders
```sql
-- Gunakan view yang sudah ada
SELECT * FROM transaction_schema.v_order_summary
WHERE customer_id = 1
ORDER BY order_date DESC;

-- Atau dengan function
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
```

#### Update Order Status
```sql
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
    
    -- Log status change
    INSERT INTO transaction_schema.order_status_history (
        order_id, status
    ) VALUES (
        p_order_id, p_status
    );
    
    RETURN FOUND;
END;
$$;
```

## 3. REST API Design (Dokumentasi)

Database dapat diintegrasikan dengan aplikasi apapun melalui REST API. Berikut adalah dokumentasi endpoint design:

### 3.1 Authentication Endpoints

**POST /api/auth/register**
- **Database Function**: `user_schema.create_user()`
- **Request Body**: `{username, email, password_hash}`
- **Response**: `{user_id, username, email}`

**POST /api/auth/login**
- **Database Query**: `SELECT * FROM user_schema.users WHERE username = ? AND password_hash = ?`
- **Request Body**: `{username, password}`
- **Response**: `{access_token, user}`

### 3.2 User Management Endpoints

**GET /api/users**
- **Database Query**: `SELECT * FROM user_schema.users`
- **Response**: `{users: [...], count: N}`

**GET /api/users/:id**
- **Database Function**: `user_schema.get_user(id)`
- **Response**: `{user: {...}}`

**PUT /api/users/:id**
- **Database Function**: `user_schema.update_user(id, email, is_active)`
- **Request Body**: `{email?, is_active?}`
- **Response**: `{message, user}`

**DELETE /api/users/:id**
- **Database Function**: `user_schema.delete_user(id)`
- **Response**: `{message}`

### 3.3 Product Management Endpoints

**GET /api/products**
- **Database Query**: `SELECT * FROM product_schema.v_product_catalog WHERE is_active = TRUE`
- **Query Params**: `category_id?, search?, page?, per_page?`
- **Response**: `{products: [...], total: N, page: N}`

**GET /api/products/:id**
- **Database Query**: `SELECT * FROM product_schema.v_product_catalog WHERE product_id = ?`
- **Response**: `{product: {...}}`

**POST /api/products**
- **Database Function**: `product_schema.create_product(...)`
- **Request Body**: `{name, slug, description, price, sku, category_id, stock_quantity}`
- **Response**: `{message, product_id}`

**PUT /api/products/:id**
- **Database Function**: `product_schema.update_product(id, ...)`
- **Request Body**: `{name?, description?, price?, stock_quantity?}`
- **Response**: `{message, product}`

**DELETE /api/products/:id**
- **Database Function**: `product_schema.delete_product(id)`
- **Response**: `{message}`

### 3.4 Transaction Management Endpoints

**GET /api/orders**
- **Database Function**: `transaction_schema.get_user_orders(customer_id, limit, offset)`
- **Query Params**: `status?, page?, per_page?`
- **Response**: `{orders: [...], total: N}`

**GET /api/orders/:id**
- **Database Query**: `SELECT * FROM transaction_schema.v_order_summary WHERE order_id = ?`
- **Response**: `{order: {...}}`

**POST /api/orders**
- **Database Function**: `transaction_schema.create_order(customer_id, shipping_address, items)`
- **Request Body**: `{shipping_address, items: [{product_id, quantity}]}`
- **Response**: `{message, order_id}`

**PUT /api/orders/:id**
- **Database Function**: `transaction_schema.update_order_status(id, status)`
- **Request Body**: `{status}`
- **Response**: `{message, order}`

**DELETE /api/orders/:id**
- **Database Function**: `transaction_schema.cancel_order(id)`
- **Response**: `{message}`

## 4. Query Transaksi dengan Validasi

### 4.1 Order Creation dengan Stock Validation

```sql
-- Function sudah ada dengan trigger untuk validasi stock
-- Atau manual dengan transaction
BEGIN;

-- Check stock
DO $$
DECLARE
    v_product_id INTEGER := 1;
    v_quantity INTEGER := 2;
    v_available INTEGER;
BEGIN
    SELECT available_quantity INTO v_available
    FROM product_schema.product_inventory
    WHERE product_id = v_product_id;
    
    IF v_available < v_quantity THEN
        RAISE EXCEPTION 'Stock tidak mencukupi. Tersedia: %', v_available;
    END IF;
END $$;

-- Create order (jika stock OK)
SELECT transaction_schema.create_order(...);

COMMIT;
```

### 4.2 Payment Processing dengan Transaction

```sql
-- Menggunakan stored procedure yang sudah ada
CALL transaction_schema.process_order_payment(
    p_order_id := 1,
    p_payment_method_id := 1,
    p_amount := 200000,
    p_transaction_id := 'TXN-12345',
    p_result_status := NULL,  -- OUT parameter
    p_result_message := NULL   -- OUT parameter
);
```

## 5. Join dan Subquery Examples

### 5.1 Join Query - Order dengan Customer dan Payment

```sql
-- Sudah ada di example_queries.sql
SELECT 
    o.id, o.order_number, o.total_amount,
    u.username, u.email,
    p.status AS payment_status, p.amount AS payment_amount
FROM transaction_schema.orders o
JOIN user_schema.users u ON o.customer_id = u.id
LEFT JOIN payment_schema.payments p ON o.id = p.order_id
WHERE o.customer_id = 1;
```

### 5.2 Subquery - Products dengan Average Rating

```sql
-- Sudah ada di example_queries.sql
SELECT 
    p.id, p.name, p.price,
    (SELECT AVG(rating) FROM product_schema.product_reviews 
     WHERE product_id = p.id AND is_approved = TRUE) AS avg_rating
FROM product_schema.products p
WHERE p.is_active = TRUE;
```

### 5.3 Complex Join - Order Details

```sql
-- Sudah ada di example_queries.sql
SELECT 
    o.order_number,
    oi.product_id,
    p.name AS product_name,
    oi.quantity,
    oi.price,
    s.tracking_number,
    s.status AS shipment_status
FROM transaction_schema.orders o
JOIN transaction_schema.order_items oi ON o.id = oi.order_id
JOIN product_schema.products p ON oi.product_id = p.id
LEFT JOIN logistics_schema.shipments s ON o.id = s.order_id
WHERE o.id = 1;
```

## 6. Autentikasi & Otorisasi di Database Level

### 6.1 Role-Based Access Control

```sql
-- Check user role
CREATE OR REPLACE FUNCTION user_schema.user_has_role(
    p_user_id INTEGER,
    p_role_name VARCHAR
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1
        FROM user_schema.user_role_mapping urm
        JOIN user_schema.user_roles ur ON urm.role_id = ur.id
        WHERE urm.user_id = p_user_id
          AND ur.role_name = p_role_name
    );
END;
$$;

-- Usage dalam function
CREATE OR REPLACE FUNCTION transaction_schema.create_order_secure(
    p_user_id INTEGER,
    p_shipping_address TEXT,
    p_items JSONB
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    -- Check if user has customer role
    IF NOT user_schema.user_has_role(p_user_id, 'customer') THEN
        RAISE EXCEPTION 'User tidak memiliki permission untuk membuat order';
    END IF;
    
    -- Proceed with order creation
    RETURN transaction_schema.create_order(p_user_id, p_shipping_address, p_items);
END;
$$;
```

### 6.2 Row-Level Security (Opsional)

```sql
-- Enable RLS pada orders table
ALTER TABLE transaction_schema.orders ENABLE ROW LEVEL SECURITY;

-- Policy: Users hanya bisa melihat order mereka sendiri
CREATE POLICY order_access_policy ON transaction_schema.orders
    FOR SELECT
    USING (customer_id = current_setting('app.user_id')::INTEGER);
```

## 7. Integration dengan Aplikasi Lain

### 7.1 PHP Integration Example

```php
<?php
// Connect to database
$conn = pg_connect("host=localhost dbname=ecommerce_enterprise user=postgres");

// Create order
$result = pg_query_params($conn, 
    "SELECT transaction_schema.create_order($1, $2, $3::jsonb)",
    [$customer_id, $shipping_address, json_encode($items)]
);

$order_id = pg_fetch_result($result, 0, 0);
?>
```

### 7.2 Node.js Integration Example

```javascript
const { Pool } = require('pg');
const pool = new Pool({
    host: 'localhost',
    database: 'ecommerce_enterprise',
    user: 'postgres'
});

// Create order
async function createOrder(customerId, shippingAddress, items) {
    const result = await pool.query(
        'SELECT transaction_schema.create_order($1, $2, $3::jsonb)',
        [customerId, shippingAddress, JSON.stringify(items)]
    );
    return result.rows[0].create_order;
}
```

### 7.3 Java Integration Example

```java
// Using JDBC
String sql = "SELECT transaction_schema.create_order(?, ?, ?::jsonb)";
PreparedStatement stmt = conn.prepareStatement(sql);
stmt.setInt(1, customerId);
stmt.setString(2, shippingAddress);
stmt.setString(3, jsonItems);
ResultSet rs = stmt.executeQuery();
int orderId = rs.getInt(1);
```

## 8. Summary

Database dirancang untuk dapat diintegrasikan dengan aplikasi apapun melalui:

1. **Database Functions** - Business logic di database layer
2. **Views** - Pre-defined queries untuk data access
3. **Stored Procedures** - Complex operations dengan transaction management
4. **API Design Documentation** - Dokumentasi endpoint untuk implementasi aplikasi
5. **Security Functions** - Role-based access control di database level

Semua CRUD operations dapat dilakukan melalui database functions tanpa perlu aplikasi web, atau dapat diintegrasikan dengan aplikasi apapun (PHP, Node.js, Java, Python, dll) sesuai kebutuhan.

