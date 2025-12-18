# Panduan Testing Database Functions

## 1. Persiapan Testing

### 1.1 Setup Database
```bash
# Pastikan database sudah dibuat dan schema sudah di-import
createdb ecommerce_enterprise

# Import semua file SQL
psql -U postgres -d ecommerce_enterprise -f database/schema.sql
psql -U postgres -d ecommerce_enterprise -f database/advanced_features.sql
psql -U postgres -d ecommerce_enterprise -f database/transactions.sql

# (Opsional) Import seed data untuk testing
psql -U postgres -d ecommerce_enterprise -f database/seed_data.sql
```

### 1.2 Koneksi ke Database
```bash
# Menggunakan psql
psql -U postgres -d ecommerce_enterprise

# Atau menggunakan pgAdmin, DBeaver, atau tools lainnya
```

## 2. Cara Testing

### 2.1 Testing Menggunakan psql (Command Line)

```bash
# Run semua test sekaligus
psql -U postgres -d ecommerce_enterprise -f database/test_functions.sql

# Run dengan output verbose
psql -U postgres -d ecommerce_enterprise -f database/test_functions.sql -a
```

### 2.2 Testing Manual di psql

```sql
-- Connect ke database
\c ecommerce_enterprise

-- Enable output messages
\set ECHO all

-- Run test file
\i database/test_functions.sql
```

### 2.3 Testing Menggunakan pgAdmin

1. Buka pgAdmin
2. Connect ke database `ecommerce_enterprise`
3. Buka Query Tool
4. Copy-paste query dari `database/test_functions.sql`
5. Execute (F5)

### 2.4 Testing Menggunakan DBeaver

1. Connect ke database PostgreSQL
2. Buka SQL Editor
3. Load file `database/test_functions.sql`
4. Execute script

## 3. Testing Individual Functions

### 3.1 Test User Management

```sql
-- Create User
SELECT user_schema.create_user('testuser', 'test@example.com', 'password_hash');

-- Get User
SELECT * FROM user_schema.get_user(1);

-- Update User
SELECT user_schema.update_user(1, 'newemail@example.com', TRUE);

-- Delete User
SELECT user_schema.delete_user(1);
```

### 3.2 Test Product Management

```sql
-- Create Product
SELECT product_schema.create_product(
    'Test Product',
    'test-product',
    'Description',
    100000,
    'SKU-001',
    1,  -- category_id
    10  -- stock_quantity
);

-- Get Products (using view)
SELECT * FROM product_schema.v_product_catalog WHERE is_active = TRUE;

-- Update Product
SELECT product_schema.update_product(1, 'Updated Name', 'New Description', 120000, 20);

-- Delete Product
SELECT product_schema.delete_product(1);
```

### 3.3 Test Transaction Management

```sql
-- Create Order
SELECT transaction_schema.create_order(
    1,  -- customer_id
    'Jl. Test No. 123',
    '[{"product_id": 1, "quantity": 2}]'::jsonb
);

-- Get User Orders
SELECT * FROM transaction_schema.get_user_orders(1, 10, 0);

-- Update Order Status
SELECT transaction_schema.update_order_status(1, 'paid');

-- Get Order Summary (using view)
SELECT * FROM transaction_schema.v_order_summary WHERE order_id = 1;
```

### 3.4 Test Stored Procedure

```sql
-- Process Order Payment
DO $$
DECLARE
    v_status VARCHAR;
    v_message TEXT;
BEGIN
    CALL transaction_schema.process_order_payment(
        1,  -- order_id
        1,  -- payment_method_id
        200000,  -- amount
        'TXN-12345',  -- transaction_id
        v_status,  -- OUT
        v_message  -- OUT
    );
    
    RAISE NOTICE 'Status: %, Message: %', v_status, v_message;
END $$;
```

## 4. Testing Views

### 4.1 Product Catalog View
```sql
SELECT 
    product_id,
    name,
    price,
    category_name,
    stock_status,
    available_quantity
FROM product_schema.v_product_catalog
WHERE is_active = TRUE
LIMIT 10;
```

### 4.2 Order Summary View
```sql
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
```

### 4.3 Sales Report View
```sql
SELECT 
    product_id,
    product_name,
    total_orders,
    total_quantity_sold,
    total_revenue
FROM transaction_schema.v_sales_report
ORDER BY total_revenue DESC
LIMIT 10;
```

## 5. Testing Join Queries

```sql
-- Order dengan Customer dan Payment
SELECT 
    o.id,
    o.order_number,
    o.total_amount,
    u.username AS customer,
    p.status AS payment_status
FROM transaction_schema.orders o
JOIN user_schema.users u ON o.customer_id = u.id
LEFT JOIN payment_schema.payments p ON o.id = p.order_id
ORDER BY o.order_date DESC
LIMIT 10;
```

## 6. Testing Subquery

```sql
-- Products dengan Average Rating
SELECT 
    p.id,
    p.name,
    p.price,
    (
        SELECT AVG(rating)
        FROM product_schema.product_reviews pr
        WHERE pr.product_id = p.id
    ) AS avg_rating
FROM product_schema.products p
WHERE p.is_active = TRUE
LIMIT 10;
```

## 7. Testing Audit Logs

```sql
-- View recent audit logs
SELECT 
    timestamp,
    table_name,
    action,
    record_id
FROM audit_schema.audit_logs
ORDER BY timestamp DESC
LIMIT 20;

-- Audit logs untuk specific table
SELECT 
    timestamp,
    action,
    old_values,
    new_values
FROM audit_schema.audit_logs
WHERE table_name = 'orders'
ORDER BY timestamp DESC;
```

## 8. Testing Error Handling

```sql
-- Test dengan invalid data (should fail)
DO $$
BEGIN
    -- Try to create order dengan stock tidak cukup
    SELECT transaction_schema.create_order(
        1,
        'Address',
        '[{"product_id": 1, "quantity": 999999}]'::jsonb
    );
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Error (expected): %', SQLERRM;
END $$;
```

## 9. Performance Testing

### 9.1 EXPLAIN ANALYZE

```sql
-- Test query performance
EXPLAIN ANALYZE
SELECT * FROM transaction_schema.v_order_summary
WHERE customer_id = 1
ORDER BY order_date DESC
LIMIT 10;
```

### 9.2 Test Index Usage

```sql
-- Check index usage
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read
FROM pg_stat_user_indexes
WHERE schemaname LIKE '%_schema'
ORDER BY idx_scan DESC;
```

## 10. Automated Testing Script

Untuk testing otomatis, gunakan script `database/test_functions.sql`:

```bash
# Run semua tests
psql -U postgres -d ecommerce_enterprise -f database/test_functions.sql

# Run dengan output ke file
psql -U postgres -d ecommerce_enterprise -f database/test_functions.sql > test_results.txt 2>&1
```

## 11. Expected Results

Setelah menjalankan test, Anda seharusnya melihat:

1. ✅ User functions berhasil create, read, update, delete
2. ✅ Product functions berhasil create, read, update, delete
3. ✅ Order functions berhasil create, read, update status
4. ✅ Stored procedure berhasil process payment
5. ✅ Views mengembalikan data yang benar
6. ✅ Join queries mengembalikan data terkait
7. ✅ Subqueries berfungsi dengan benar
8. ✅ Audit logs mencatat perubahan
9. ✅ Error handling menangani error dengan benar

## 12. Troubleshooting

### Error: Function tidak ditemukan
```sql
-- Pastikan advanced_features.sql sudah di-import
SELECT routine_name, routine_schema
FROM information_schema.routines
WHERE routine_schema LIKE '%_schema'
ORDER BY routine_schema, routine_name;
```

### Error: Table tidak ditemukan
```sql
-- Pastikan schema.sql sudah di-import
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_schema LIKE '%_schema'
ORDER BY table_schema, table_name;
```

### Error: Permission denied
```sql
-- Grant permissions jika diperlukan
GRANT USAGE ON SCHEMA user_schema TO postgres;
GRANT ALL ON ALL TABLES IN SCHEMA user_schema TO postgres;
```

## 13. Testing Checklist

- [ ] User CRUD functions bekerja
- [ ] Product CRUD functions bekerja
- [ ] Transaction CRUD functions bekerja
- [ ] Stored procedure process_order_payment bekerja
- [ ] Views mengembalikan data benar
- [ ] Join queries bekerja
- [ ] Subqueries bekerja
- [ ] Audit logging bekerja
- [ ] Error handling bekerja
- [ ] Performance acceptable (< 100ms untuk query umum)

## 14. Integration Testing dengan Tools Eksternal

Jika ingin testing seperti API endpoint, bisa menggunakan:

### 14.1 PostgreSQL REST API (PostgREST)
```bash
# Install PostgREST
# Setup PostgREST untuk expose database sebagai REST API
# Testing bisa dilakukan dengan curl atau Postman
```

### 14.2 HTTP Request via Database Function
```sql
-- Install extension untuk HTTP requests (jika diperlukan)
CREATE EXTENSION IF NOT EXISTS http;

-- Test HTTP call (contoh)
SELECT http_get('https://api.example.com/test');
```

Namun untuk pure database testing, semua testing dilakukan langsung melalui SQL queries dan functions seperti yang dijelaskan di atas.

