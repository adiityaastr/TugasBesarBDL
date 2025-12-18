# Dokumentasi Enterprise Level

## 1. Arsitektur Database Enterprise

### 1.1 Overview
Sistem database enterprise menggunakan PostgreSQL 15+ dengan arsitektur modular berbasis Domain-Driven Design (DDD). Setiap modul memiliki schema sendiri dengan bounded context yang jelas.

### 1.2 Komponen Arsitektur

#### Main Database
- **Database**: `ecommerce_enterprise`
- **Engine**: PostgreSQL 15+
- **Location**: Primary Data Center
- **Role**: Master database untuk semua write operations

#### Replication Strategy
- **Master-Slave Replication**: Streaming replication untuk high availability
- **Read Replicas**: 2-3 read replicas untuk distribusi beban read operations
- **Failover**: Automatic failover dengan monitoring

#### Sharding Strategy (Opsional)
- **Sharding Key**: `customer_id` (hash-based)
- **Shard Count**: 4 shards (dapat di-scale)
- **Sharded Tables**: `orders`, `order_items`, `payments`

### 1.3 Diagram Arsitektur

```
┌─────────────────────────────────────────────────────────────┐
│                    Application Layer                         │
│  (Web App, Mobile App, Admin Dashboard, API Gateway)         │
└──────────────────────┬───────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│                    API Gateway / Load Balancer               │
└──────────────────────┬───────────────────────────────────────┘
                       │
        ┌──────────────┼──────────────┐
        │              │              │
        ▼              ▼              ▼
┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│  Read API    │ │  Write API   │ │  Admin API   │
└──────┬───────┘ └──────┬───────┘ └──────┬───────┘
       │                │                │
       │                │                │
       ▼                ▼                ▼
┌─────────────────────────────────────────────────────────────┐
│              Database Layer (PostgreSQL)                     │
│                                                              │
│  ┌──────────────┐         ┌──────────────┐                  │
│  │  Master DB   │◄───────►│  Slave DB    │                  │
│  │  (Write)     │ Repl    │  (Read)      │                  │
│  └──────┬───────┘         └──────────────┘                  │
│         │                                                   │
│         ├──► Shard 1 (users 0-25%)                          │
│         ├──► Shard 2 (users 25-50%)                        │
│         ├──► Shard 3 (users 50-75%)                        │
│         └──► Shard 4 (users 75-100%)                       │
│                                                              │
│  ┌──────────────────────────────────────────┐              │
│  │  Schemas:                                  │              │
│  │  - user_schema                             │              │
│  │  - product_schema                          │              │
│  │  - transaction_schema                      │              │
│  │  - logistics_schema                        │              │
│  │  - payment_schema                          │              │
│  │  - audit_schema                            │              │
│  │  - shared_schema                           │              │
│  └──────────────────────────────────────────┘              │
└─────────────────────────────────────────────────────────────┘
                       │
                       ▼
┌─────────────────────────────────────────────────────────────┐
│              External Services Integration                   │
│  - Payment Gateway (Stripe, Midtrans)                        │
│  - Shipping Providers (JNE, J&T)                             │
│  - Notification Services (Email, SMS, Push)                  │
└─────────────────────────────────────────────────────────────┘
```

## 2. ERD High-Level & Per Modul

### 2.1 ERD High-Level

**Total Entitas**: 20+ entitas
**Relasi**:
- 1-1: `users` ↔ `user_profiles`, `products` ↔ `product_inventory`, `orders` ↔ `payments`
- 1-N: `users` → `orders`, `orders` → `order_items`, `products` → `order_items`
- N-N: `users` ↔ `user_roles` (via `user_role_mapping`)

### 2.2 ERD Per Modul

#### User Management Module
- **Entities**: users, user_profiles, user_roles, user_role_mapping, user_sessions
- **Relations**: users 1-1 user_profiles, users N-N user_roles

#### Product Management Module
- **Entities**: products, product_categories, product_inventory, product_images, product_reviews
- **Relations**: categories 1-N products, products 1-1 inventory

#### Transaction Management Module
- **Entities**: orders, order_items, shopping_carts, order_status_history
- **Relations**: orders 1-N order_items, orders N-1 users

#### Logistics Management Module
- **Entities**: warehouses, shipments, shipment_tracking, inventory_movements
- **Relations**: orders 1-N shipments, shipments 1-N tracking

#### Payment Management Module
- **Entities**: payments, payment_methods, payment_transactions, refunds
- **Relations**: orders 1-1 payments, payments 1-N transactions

## 3. Penjelasan Inter-Module Communication

### 3.1 Foreign Key Relationships

Modul berkomunikasi melalui foreign key dengan naming convention yang jelas:

```sql
-- Transaction → User
transaction_schema.orders.customer_id → user_schema.users.id

-- Transaction → Product
transaction_schema.order_items.product_id → product_schema.products.id

-- Payment → Transaction
payment_schema.payments.order_id → transaction_schema.orders.id

-- Logistics → Transaction
logistics_schema.shipments.order_id → transaction_schema.orders.id
```

### 3.2 Event-Driven Communication

Database triggers mengirim events ke message queue untuk asynchronous communication:

```sql
-- Trigger: Order status changed → Event: 'order.status.changed'
-- Subscribers: Payment Service, Logistics Service, Notification Service
```

### 3.3 API-Based Communication

Modul berkomunikasi melalui REST API untuk loose coupling:

```
Transaction Service → Payment Service API → Process Payment
Transaction Service → Logistics Service API → Create Shipment
```

### 3.4 Shared Kernel Pattern

Data referensi bersama disimpan di `shared_schema`:
- `countries`, `provinces`, `cities` - Untuk validasi alamat
- `currencies` - Untuk format harga
- `system_configurations` - Konfigurasi global

## 4. Keamanan & Backup Strategy

### 4.1 Keamanan Database

#### Authentication & Authorization
- **Role-Based Access Control (RBAC)**: Setiap user memiliki role dengan permissions spesifik
- **Password Security**: Bcrypt hashing dengan salt
- **JWT Authentication**: Token-based authentication untuk API access

#### Data Encryption
- **At Rest**: Database encryption menggunakan PostgreSQL TDE (Transparent Data Encryption)
- **In Transit**: SSL/TLS untuk semua koneksi database
- **Sensitive Data**: Payment information di-encrypt dengan AES-256

#### SQL Injection Prevention
- **Prepared Statements**: Semua queries menggunakan parameterized queries
- **Input Validation**: Validasi input di application layer
- **Least Privilege**: Database users memiliki minimal required permissions

#### Access Control
```sql
-- Create role untuk application
CREATE ROLE app_user WITH LOGIN PASSWORD 'secure_password';

-- Grant permissions per schema
GRANT USAGE ON SCHEMA user_schema TO app_user;
GRANT SELECT, INSERT, UPDATE ON ALL TABLES IN SCHEMA user_schema TO app_user;

-- Revoke dangerous permissions
REVOKE DELETE ON ALL TABLES IN SCHEMA user_schema FROM app_user;
```

### 4.2 Backup Strategy

#### Backup Types

**1. Full Backup**
- **Frequency**: Daily
- **Retention**: 30 days
- **Method**: `pg_dump` dengan compression
- **Storage**: Off-site backup storage

**2. Incremental Backup**
- **Frequency**: Every 6 hours
- **Method**: WAL (Write-Ahead Log) archiving
- **Retention**: 7 days

**3. Point-in-Time Recovery (PITR)**
- **Enabled**: Yes
- **WAL Archiving**: Continuous
- **Recovery Window**: 7 days

#### Backup Scripts

```bash
#!/bin/bash
# Daily full backup
pg_dump -h localhost -U postgres -F c -b -v -f "/backup/ecommerce_$(date +%Y%m%d).dump" ecommerce_enterprise

# Compress old backups
find /backup -name "*.dump" -mtime +30 -exec gzip {} \;

# Delete backups older than 90 days
find /backup -name "*.dump.gz" -mtime +90 -delete
```

#### Backup Verification
- **Test Restore**: Weekly test restore untuk memastikan backup valid
- **Monitoring**: Alert jika backup gagal
- **Documentation**: Log semua backup operations

### 4.3 Disaster Recovery

#### Recovery Time Objective (RTO)
- **Target**: < 4 hours
- **Strategy**: Master-Slave replication dengan automatic failover

#### Recovery Point Objective (RPO)
- **Target**: < 1 hour data loss
- **Strategy**: Continuous WAL archiving dengan 1-hour replication lag

#### Disaster Recovery Plan
1. **Detection**: Automated monitoring detects failure
2. **Failover**: Automatic failover ke slave database
3. **Notification**: Alert team untuk manual intervention jika diperlukan
4. **Recovery**: Restore dari backup jika diperlukan
5. **Verification**: Verify data integrity setelah recovery

## 5. Penanganan Transaksi Besar

### 5.1 Transaction Management

#### ACID Properties
- **Atomicity**: Semua operasi dalam transaction berhasil atau semua rollback
- **Consistency**: Database tetap dalam state valid setelah transaction
- **Isolation**: Transactions tidak saling interfere
- **Durability**: Committed transactions persist meskipun system failure

#### Transaction Isolation Levels
- **Default**: READ COMMITTED
- **Critical Operations**: SERIALIZABLE untuk financial transactions

### 5.2 Handling Large Transactions

#### Batch Processing
```sql
-- Process orders in batches
DO $$
DECLARE
    batch_size INTEGER := 1000;
    processed INTEGER := 0;
BEGIN
    LOOP
        -- Process batch
        UPDATE transaction_schema.orders
        SET status = 'processing'
        WHERE id IN (
            SELECT id FROM transaction_schema.orders
            WHERE status = 'pending'
            LIMIT batch_size
        );
        
        GET DIAGNOSTICS processed = ROW_COUNT;
        EXIT WHEN processed = 0;
        
        COMMIT;
    END LOOP;
END $$;
```

#### Chunked Updates
```sql
-- Update large dataset in chunks
DO $$
DECLARE
    chunk_size INTEGER := 10000;
    offset_val INTEGER := 0;
BEGIN
    LOOP
        UPDATE product_schema.product_inventory
        SET updated_at = CURRENT_TIMESTAMP
        WHERE id BETWEEN offset_val AND offset_val + chunk_size;
        
        offset_val := offset_val + chunk_size;
        EXIT WHEN NOT FOUND;
        
        COMMIT;
    END LOOP;
END $$;
```

### 5.3 Lock Management

#### Row-Level Locking
```sql
-- Select for update (pessimistic locking)
SELECT * FROM product_schema.product_inventory
WHERE product_id = 1
FOR UPDATE;

-- Update dengan lock
UPDATE product_schema.product_inventory
SET stock_quantity = stock_quantity - 1
WHERE product_id = 1
RETURNING *;
```

#### Deadlock Prevention
- Keep transaction duration minimal
- Access tables in consistent order
- Use appropriate isolation levels
- Monitor dan log deadlocks

## 6. Contoh Query Kritis

### 6.1 Order Processing Query

```sql
-- Complete order processing dengan transaction
BEGIN;

-- Create order
INSERT INTO transaction_schema.orders (...)
RETURNING id INTO v_order_id;

-- Add order items dengan stock validation
INSERT INTO transaction_schema.order_items (...)
SELECT ... WHERE product_schema.get_product_availability(product_id, quantity);

-- Reserve inventory
UPDATE product_schema.product_inventory
SET reserved_quantity = reserved_quantity + quantity
WHERE product_id IN (...);

-- Process payment
CALL transaction_schema.process_order_payment(...);

COMMIT;
```

### 6.2 Sales Report Query

```sql
-- Monthly sales report dengan aggregation
SELECT 
    DATE_TRUNC('month', order_date) AS month,
    COUNT(*) AS total_orders,
    SUM(total_amount) AS total_revenue,
    AVG(total_amount) AS avg_order_value,
    COUNT(DISTINCT customer_id) AS unique_customers
FROM transaction_schema.orders
WHERE status = 'delivered'
  AND order_date >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY DATE_TRUNC('month', order_date)
ORDER BY month DESC;
```

### 6.3 Inventory Management Query

```sql
-- Check low stock products
SELECT 
    p.id,
    p.name,
    p.sku,
    pi.stock_quantity,
    pi.reorder_level,
    pi.available_quantity
FROM product_schema.products p
JOIN product_schema.product_inventory pi ON p.id = pi.product_id
WHERE pi.available_quantity <= pi.reorder_level
  AND p.is_active = TRUE
ORDER BY pi.available_quantity ASC;
```

### 6.4 Audit Trail Query

```sql
-- Track all changes to order
SELECT 
    al.timestamp,
    al.action,
    al.old_values->>'status' AS old_status,
    al.new_values->>'status' AS new_status,
    u.username AS changed_by
FROM audit_schema.audit_logs al
LEFT JOIN user_schema.users u ON al.user_id = u.id
WHERE al.table_name = 'orders'
  AND al.record_id = 12345
ORDER BY al.timestamp DESC;
```

## 7. Diagram Integrasi API

### 7.1 API Integration Flow

```
┌──────────────┐
│   Client     │
│  (Browser)   │
└──────┬───────┘
       │ HTTPS
       ▼
┌─────────────────────────────────────┐
│         API Gateway                  │
│  - Authentication (JWT)              │
│  - Rate Limiting                     │
│  - Request Routing                   │
└──────┬──────────────────────────────┘
       │
       ├──────────────┬──────────────┐
       │              │              │
       ▼              ▼              ▼
┌──────────┐  ┌──────────┐  ┌──────────┐
│   User   │  │ Product  │  │Transaction│
│  Service │  │ Service  │  │  Service  │
└────┬─────┘  └────┬─────┘  └─────┬─────┘
     │            │              │
     │            │              │
     └────────────┼──────────────┘
                  │
                  ▼
         ┌─────────────────┐
         │   Database      │
         │  (PostgreSQL)   │
         └─────────────────┘
                  │
        ┌─────────┼─────────┐
        │         │         │
        ▼         ▼         ▼
   ┌────────┐ ┌────────┐ ┌────────┐
   │Payment │ │Shipping│ │Email   │
   │Gateway │ │Provider│ │Service │
   └────────┘ └────────┘ └────────┘
```

### 7.2 API Endpoints

#### User Management API
- `POST /api/auth/register` - Register user
- `POST /api/auth/login` - Login
- `GET /api/users` - List users
- `GET /api/users/:id` - Get user
- `PUT /api/users/:id` - Update user
- `DELETE /api/users/:id` - Delete user

#### Product Management API
- `GET /api/products` - List products
- `GET /api/products/:id` - Get product
- `POST /api/products` - Create product
- `PUT /api/products/:id` - Update product
- `DELETE /api/products/:id` - Delete product

#### Transaction Management API
- `GET /api/orders` - List orders
- `GET /api/orders/:id` - Get order
- `POST /api/orders` - Create order
- `PUT /api/orders/:id` - Update order
- `DELETE /api/orders/:id` - Cancel order

### 7.3 External Service Integration

#### Payment Gateway Integration
```python
# Example: Process payment
def process_payment(order_id, amount):
    # Call payment gateway API
    response = payment_gateway.charge(
        amount=amount,
        order_id=order_id,
        callback_url=callback_url
    )
    
    # Update payment record in database
    payment = Payment.query.filter_by(order_id=order_id).first()
    payment.status = 'processing'
    payment.gateway_transaction_id = response.transaction_id
    db.session.commit()
    
    return response
```

#### Shipping Provider Integration
```python
# Example: Create shipment
def create_shipment(order_id):
    order = Order.query.get(order_id)
    
    # Call shipping provider API
    shipment = shipping_provider.create_shipment(
        order_number=order.order_number,
        recipient_address=order.shipping_address,
        weight=calculate_order_weight(order)
    )
    
    # Save shipment record
    db_shipment = Shipment(
        order_id=order_id,
        tracking_number=shipment.tracking_number,
        carrier=shipment.carrier,
        status='preparing'
    )
    db.session.add(db_shipment)
    db.session.commit()
    
    return db_shipment
```

## 8. Monitoring & Maintenance

### 8.1 Database Monitoring

#### Key Metrics
- **Connection Count**: Monitor active connections
- **Query Performance**: Track slow queries
- **Disk Usage**: Monitor database size
- **Replication Lag**: Monitor slave lag
- **Cache Hit Ratio**: Should be > 99%

#### Monitoring Tools
- **pg_stat_statements**: Query performance statistics
- **pg_stat_activity**: Active connections and queries
- **pg_stat_database**: Database-level statistics
- **Prometheus + Grafana**: External monitoring dashboard

### 8.2 Maintenance Schedule

#### Daily
- Monitor backup completion
- Check replication status
- Review error logs

#### Weekly
- Run `ANALYZE` on all tables
- Review slow query log
- Check disk space usage

#### Monthly
- Review and optimize indexes
- Archive old audit logs
- Review and update statistics

#### Quarterly
- Review unused indexes
- Plan capacity expansion
- Review and update disaster recovery plan

## 9. Scalability Considerations

### 9.1 Vertical Scaling
- Increase CPU, RAM, disk untuk single server
- Limit: Hardware constraints

### 9.2 Horizontal Scaling
- Read replicas untuk read operations
- Sharding untuk write operations
- Connection pooling (PgBouncer)

### 9.3 Caching Strategy
- Application-level caching (Redis)
- Query result caching
- Materialized views untuk reports

### 9.4 Future Enhancements
- Implement read replicas untuk high availability
- Consider NoSQL untuk specific use cases (product search)
- Implement CDN untuk static assets
- Microservices architecture untuk better scalability

