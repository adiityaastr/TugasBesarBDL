# Panduan Testing Database Functions - MySQL Version

## 1. Persiapan Testing

### 1.1 Setup Database
```bash
# Pastikan MySQL sudah running
mysql -u root -p

# Import semua file SQL
mysql -u root -p < database/schema_mysql.sql
mysql -u root -p < database/advanced_features_mysql.sql

# (Opsional) Import seed data untuk testing
mysql -u root -p < database/seed_data_mysql.sql
```

### 1.2 Koneksi ke Database
```bash
# Menggunakan mysql command line
mysql -u root -p ecommerce_enterprise

# Atau menggunakan MySQL Workbench, phpMyAdmin, atau tools lainnya
```

## 2. Cara Testing

### 2.1 Testing Menggunakan mysql (Command Line)

```bash
# Run semua test sekaligus
mysql -u root -p ecommerce_enterprise < database/test_functions_mysql.sql

# Run dengan output verbose
mysql -u root -p ecommerce_enterprise < database/test_functions_mysql.sql -v
```

### 2.2 Testing Manual di mysql

```sql
-- Connect ke database
USE ecommerce_enterprise;

-- Run test file
SOURCE database/test_functions_mysql.sql;
```

### 2.3 Testing Menggunakan MySQL Workbench

1. Buka MySQL Workbench
2. Connect ke database MySQL
3. Buka SQL Editor
4. Load file `database/test_functions_mysql.sql`
5. Execute script (Ctrl+Shift+Enter)

### 2.4 Testing Menggunakan phpMyAdmin

1. Login ke phpMyAdmin
2. Pilih database `ecommerce_enterprise`
3. Klik tab "SQL"
4. Copy-paste query dari `database/test_functions_mysql.sql`
5. Klik "Go"

## 3. Testing Individual Functions

### 3.1 Test User Management

```sql
-- Create User
SELECT user_create_user('testuser', 'test@example.com', 'password_hash');

-- Get User
CALL user_get_user(1);

-- Update User
CALL user_update_user(1, 'newemail@example.com', TRUE);

-- Delete User
CALL user_delete_user(1);
```

### 3.2 Test Product Management

```sql
-- Create Product
SELECT product_create_product(
    'Test Product',
    'test-product',
    'Description',
    100000,
    'SKU-001',
    1,  -- category_id
    10  -- stock_quantity
);

-- Get Products (using view)
SELECT * FROM product_v_product_catalog WHERE is_active = TRUE;

-- Update Product
CALL product_update_product(1, 'Updated Name', 'New Description', 120000, 20);

-- Delete Product
CALL product_delete_product(1);
```

### 3.3 Test Transaction Management

```sql
-- Create Order
SELECT transaction_create_order(
    1,  -- customer_id
    'Jl. Test No. 123',
    JSON_ARRAY(
        JSON_OBJECT('product_id', 1, 'quantity', 2)
    )
);

-- Get User Orders
CALL transaction_get_user_orders(1, 10, 0);

-- Update Order Status
CALL transaction_update_order_status(1, 'paid');

-- Get Order Summary (using view)
SELECT * FROM transaction_v_order_summary WHERE order_id = 1;
```

### 3.4 Test Stored Procedure

```sql
-- Process Order Payment
SET @order_id = 1;
SET @order_total = (SELECT total_amount FROM transaction_orders WHERE id = @order_id);

CALL transaction_process_order_payment(
    @order_id,
    1,  -- payment_method_id
    @order_total,
    'TXN-12345',
    @result_status,
    @result_message
);

SELECT @result_status AS status, @result_message AS message;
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
FROM product_v_product_catalog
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
FROM transaction_v_order_summary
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
FROM transaction_v_sales_report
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
FROM transaction_orders o
JOIN user_users u ON o.customer_id = u.id
LEFT JOIN payment_payments p ON o.id = p.order_id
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
        FROM product_product_reviews pr
        WHERE pr.product_id = p.id
    ) AS avg_rating
FROM product_products p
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
FROM audit_audit_logs
ORDER BY timestamp DESC
LIMIT 20;

-- Audit logs untuk specific table
SELECT 
    timestamp,
    action,
    old_values,
    new_values
FROM audit_audit_logs
WHERE table_name = 'orders'
ORDER BY timestamp DESC;
```

## 8. Testing Error Handling

```sql
-- Test dengan invalid data (should fail)
-- MySQL akan throw error jika stock tidak cukup (trigger akan catch)
INSERT INTO transaction_order_items (order_id, product_id, quantity, price)
VALUES (1, 1, 999999, 100000);
-- Expected: Error karena stock tidak mencukupi
```

## 9. Performance Testing

### 9.1 EXPLAIN

```sql
-- Test query performance
EXPLAIN
SELECT * FROM transaction_v_order_summary
WHERE customer_id = 1
ORDER BY order_date DESC
LIMIT 10;
```

### 9.2 Test Index Usage

```sql
-- Check index usage (MySQL 5.7+)
SELECT 
    TABLE_SCHEMA,
    TABLE_NAME,
    INDEX_NAME,
    SEQ_IN_INDEX,
    COLUMN_NAME
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_enterprise'
ORDER BY TABLE_NAME, INDEX_NAME, SEQ_IN_INDEX;
```

## 10. Perbedaan MySQL vs PostgreSQL

### 10.1 Syntax Differences

| Feature | PostgreSQL | MySQL |
|---------|-----------|-------|
| Auto Increment | SERIAL | AUTO_INCREMENT |
| JSON | JSONB | JSON |
| Schema | CREATE SCHEMA | Prefix table names |
| Functions | plpgsql | SQL/Stored Procedures |
| RETURN TABLE | Supported | Use Stored Procedures |
| DO blocks | Supported | Not supported |

### 10.2 Function vs Stored Procedure

**PostgreSQL**: Functions dapat return table
```sql
CREATE FUNCTION get_users() RETURNS TABLE(...)
```

**MySQL**: Functions hanya return scalar, gunakan Stored Procedures untuk return result set
```sql
CREATE PROCEDURE get_users()
BEGIN
    SELECT * FROM users;
END
```

## 11. Troubleshooting

### Error: Function tidak ditemukan
```sql
-- Check functions
SHOW FUNCTION STATUS WHERE Db = 'ecommerce_enterprise';

-- Check stored procedures
SHOW PROCEDURE STATUS WHERE Db = 'ecommerce_enterprise';
```

### Error: Table tidak ditemukan
```sql
-- Check tables
SHOW TABLES FROM ecommerce_enterprise;

-- Check specific table
DESCRIBE user_users;
```

### Error: Permission denied
```sql
-- Grant permissions jika diperlukan
GRANT ALL PRIVILEGES ON ecommerce_enterprise.* TO 'your_user'@'localhost';
FLUSH PRIVILEGES;
```

### Error: JSON functions not available
```sql
-- Check MySQL version (JSON support requires MySQL 5.7+)
SELECT VERSION();

-- If MySQL < 5.7, upgrade atau gunakan TEXT dengan manual parsing
```

## 12. Testing Checklist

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

## 13. Notes untuk MySQL

1. **JSON Support**: MySQL 5.7+ required untuk JSON functions
2. **Generated Columns**: MySQL 5.7+ required untuk GENERATED ALWAYS AS
3. **Check Constraints**: MySQL 8.0.16+ required untuk CHECK constraints
4. **Stored Procedures**: Semua CRUD operations menggunakan stored procedures karena MySQL functions tidak bisa return result sets
5. **Triggers**: Syntax sedikit berbeda dari PostgreSQL tapi fungsionalitas sama

## 14. Quick Reference

```sql
-- List all functions
SHOW FUNCTION STATUS WHERE Db = 'ecommerce_enterprise';

-- List all procedures
SHOW PROCEDURE STATUS WHERE Db = 'ecommerce_enterprise';

-- List all triggers
SHOW TRIGGERS FROM ecommerce_enterprise;

-- List all views
SHOW FULL TABLES FROM ecommerce_enterprise WHERE Table_type = 'VIEW';

-- Check table structure
DESCRIBE user_users;

-- Check indexes
SHOW INDEXES FROM user_users;
```

