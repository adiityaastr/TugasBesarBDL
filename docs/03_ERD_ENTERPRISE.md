# ERD Enterprise - Domain-Driven Design

## 1. Pendekatan Domain-Driven Design (DDD)

Sistem menggunakan pendekatan DDD dengan **Bounded Context** untuk setiap modul. Setiap modul memiliki domain model sendiri yang independen namun dapat berkomunikasi melalui shared kernel dan events.

## 2. Bounded Context per Modul

### 2.1 User Management Context
**Domain**: Manajemen identitas dan akses pengguna
**Entities**: User, UserProfile, UserRole, UserSession

### 2.2 Product Management Context
**Domain**: Katalog produk dan inventory
**Entities**: Product, ProductCategory, ProductInventory, ProductReview

### 2.3 Transaction Management Context
**Domain**: Order dan transaksi penjualan
**Entities**: Order, OrderItem, ShoppingCart

### 2.4 Logistics Management Context
**Domain**: Pengiriman dan warehouse
**Entities**: Warehouse, Shipment, ShipmentTracking, InventoryMovement

### 2.5 Payment Management Context
**Domain**: Pembayaran dan refund
**Entities**: Payment, PaymentMethod, PaymentTransaction, Refund

## 3. ERD High-Level (10+ Entitas)

### 3.1 Entitas Utama

#### User Management Module
1. **users** (1-N dengan user_profiles, 1-N dengan orders)
2. **user_profiles** (N-1 dengan users)
3. **user_roles** (N-N dengan users melalui user_role_mapping)

#### Product Management Module
4. **products** (N-1 dengan product_categories, 1-N dengan order_items)
5. **product_categories** (1-N dengan products, self-referencing untuk hierarki)
6. **product_inventory** (1-1 dengan products)

#### Transaction Management Module
7. **orders** (N-1 dengan users, 1-N dengan order_items, 1-1 dengan payments)
8. **order_items** (N-1 dengan orders, N-1 dengan products)

#### Logistics Management Module
9. **shipments** (N-1 dengan orders, 1-N dengan shipment_tracking)
10. **warehouses** (1-N dengan inventory_movements)

#### Payment Management Module
11. **payments** (N-1 dengan orders, 1-N dengan payment_transactions)
12. **payment_methods** (1-N dengan payments)

### 3.2 Relasi Antar Entitas

#### Relasi 1-1 (One-to-One)
- `users` ↔ `user_profiles` (1 user memiliki 1 profile)
- `products` ↔ `product_inventory` (1 product memiliki 1 inventory record)
- `orders` ↔ `payments` (1 order memiliki 1 payment record)

#### Relasi 1-N (One-to-Many)
- `users` → `orders` (1 user dapat memiliki banyak orders)
- `product_categories` → `products` (1 kategori memiliki banyak products)
- `orders` → `order_items` (1 order memiliki banyak items)
- `orders` → `shipments` (1 order dapat memiliki banyak shipments untuk multi-item)
- `payments` → `payment_transactions` (1 payment dapat memiliki banyak transaction history)
- `warehouses` → `inventory_movements` (1 warehouse memiliki banyak movements)

#### Relasi N-N (Many-to-Many)
- `users` ↔ `user_roles` (melalui `user_role_mapping`)
- `products` ↔ `product_categories` (melalui `product_category_mapping` untuk multiple categories)

## 4. ERD Diagram Text Representation

```
┌─────────────────┐
│     users       │
│─────────────────│
│ id (PK)         │
│ username (UQ)   │
│ email (UQ)      │
│ password_hash   │
│ created_at      │
│ updated_at      │
└────────┬────────┘
         │ 1
         │
         │ N
┌────────▼────────┐      ┌─────────────────┐
│  user_profiles  │      │    orders       │
│─────────────────│      │─────────────────│
│ id (PK)         │      │ id (PK)         │
│ user_id (FK)    │      │ customer_id(FK) │
│ first_name      │      │ order_date      │
│ last_name       │      │ total_amount    │
│ phone           │      │ status          │
│ address         │      │ created_at      │
└─────────────────┘      └────────┬────────┘
                                  │ 1
                                  │
                                  │ N
                         ┌────────▼────────┐
                         │  order_items   │
                         │────────────────│
                         │ id (PK)        │
                         │ order_id (FK)  │
                         │ product_id(FK) │
                         │ quantity       │
                         │ price          │
                         └────────┬───────┘
                                  │ N
                                  │
                                  │ 1
                         ┌────────▼────────┐
                         │    products    │
                         │────────────────│
                         │ id (PK)        │
                         │ name           │
                         │ description    │
                         │ price          │
                         │ category_id(FK)│
                         └────────┬───────┘
                                  │ N
                                  │
                                  │ 1
                         ┌────────▼────────┐      ┌─────────────────┐
                         │product_categories│      │ product_inventory│
                         │─────────────────│      │─────────────────│
                         │ id (PK)         │      │ id (PK)         │
                         │ name            │      │ product_id(FK)  │
                         │ parent_id (FK)  │      │ stock_quantity  │
                         │                 │      │ reserved_qty    │
                         └─────────────────┘      └─────────────────┘

┌─────────────────┐      1      ┌─────────────────┐
│     orders      │─────────────│    payments     │
│─────────────────│             │─────────────────│
│ id (PK)         │             │ id (PK)         │
│ customer_id(FK) │             │ order_id (FK)   │
│ order_date      │             │ amount          │
│ total_amount    │             │ payment_method  │
│ status          │             │ status          │
└────────┬────────┘             └─────────────────┘
         │ 1
         │
         │ N
┌────────▼────────┐
│   shipments     │
│─────────────────│
│ id (PK)         │
│ order_id (FK)   │
│ warehouse_id(FK)│
│ tracking_number │
│ status          │
└────────┬────────┘
         │ 1
         │
         │ N
┌────────▼────────┐
│shipment_tracking│
│─────────────────│
│ id (PK)         │
│ shipment_id(FK) │
│ status          │
│ location        │
│ timestamp       │
└─────────────────┘

┌─────────────────┐      N      ┌─────────────────┐
│     users       │◄─────────────│ user_role_mapping│
│─────────────────│             │─────────────────│
│ id (PK)         │             │ user_id (FK)    │
│ username        │             │ role_id (FK)    │
└─────────────────┘             └────────┬────────┘
                                         │ N
                                         │
                                         │ 1
                                ┌────────▼────────┐
                                │   user_roles   │
                                │────────────────│
                                │ id (PK)        │
                                │ role_name      │
                                │ permissions    │
                                └────────────────┘
```

## 5. Atribut Detail per Entitas

### 5.1 User Management Entities

**users**
- id (PK, SERIAL)
- username (VARCHAR(50), UNIQUE, NOT NULL)
- email (VARCHAR(100), UNIQUE, NOT NULL)
- password_hash (VARCHAR(255), NOT NULL)
- is_active (BOOLEAN, DEFAULT TRUE)
- created_at (TIMESTAMP)
- updated_at (TIMESTAMP)

**user_profiles**
- id (PK, SERIAL)
- user_id (FK → users.id, UNIQUE)
- first_name (VARCHAR(100))
- last_name (VARCHAR(100))
- phone (VARCHAR(20))
- date_of_birth (DATE)
- address (TEXT)
- city (VARCHAR(100))
- postal_code (VARCHAR(10))

**user_roles**
- id (PK, SERIAL)
- role_name (VARCHAR(50), UNIQUE)
- description (TEXT)
- permissions (JSONB)

**user_role_mapping** (Junction Table)
- user_id (FK → users.id)
- role_id (FK → user_roles.id)
- PRIMARY KEY (user_id, role_id)

### 5.2 Product Management Entities

**product_categories**
- id (PK, SERIAL)
- name (VARCHAR(100), NOT NULL)
- slug (VARCHAR(100), UNIQUE)
- parent_id (FK → product_categories.id, NULLABLE untuk root)
- description (TEXT)
- created_at (TIMESTAMP)

**products**
- id (PK, SERIAL)
- name (VARCHAR(200), NOT NULL)
- slug (VARCHAR(200), UNIQUE)
- description (TEXT)
- price (DECIMAL(10,2), NOT NULL, CHECK > 0)
- category_id (FK → product_categories.id)
- sku (VARCHAR(50), UNIQUE)
- is_active (BOOLEAN, DEFAULT TRUE)
- created_at (TIMESTAMP)
- updated_at (TIMESTAMP)

**product_inventory**
- id (PK, SERIAL)
- product_id (FK → products.id, UNIQUE)
- stock_quantity (INTEGER, NOT NULL, CHECK >= 0)
- reserved_quantity (INTEGER, DEFAULT 0, CHECK >= 0)
- reorder_level (INTEGER, DEFAULT 10)
- last_restocked_at (TIMESTAMP)

### 5.3 Transaction Management Entities

**orders**
- id (PK, SERIAL)
- order_number (VARCHAR(50), UNIQUE, NOT NULL)
- customer_id (FK → users.id, NOT NULL)
- order_date (TIMESTAMP, DEFAULT NOW())
- total_amount (DECIMAL(10,2), NOT NULL, CHECK >= 0)
- status (VARCHAR(20), CHECK IN ('pending', 'paid', 'processing', 'shipped', 'delivered', 'cancelled'))
- shipping_address (TEXT, NOT NULL)
- notes (TEXT)
- created_at (TIMESTAMP)
- updated_at (TIMESTAMP)

**order_items**
- id (PK, SERIAL)
- order_id (FK → orders.id, NOT NULL)
- product_id (FK → products.id, NOT NULL)
- quantity (INTEGER, NOT NULL, CHECK > 0)
- price (DECIMAL(10,2), NOT NULL, CHECK > 0)
- subtotal (DECIMAL(10,2), GENERATED ALWAYS AS (quantity * price) STORED)

### 5.4 Logistics Management Entities

**warehouses**
- id (PK, SERIAL)
- name (VARCHAR(100), NOT NULL)
- address (TEXT, NOT NULL)
- city (VARCHAR(100))
- capacity (INTEGER)
- is_active (BOOLEAN, DEFAULT TRUE)

**shipments**
- id (PK, SERIAL)
- order_id (FK → orders.id, NOT NULL)
- warehouse_id (FK → warehouses.id)
- tracking_number (VARCHAR(100), UNIQUE)
- shipping_method (VARCHAR(50))
- status (VARCHAR(20), CHECK IN ('preparing', 'shipped', 'in_transit', 'delivered', 'failed'))
- shipped_at (TIMESTAMP)
- estimated_delivery (DATE)
- created_at (TIMESTAMP)

**shipment_tracking**
- id (PK, SERIAL)
- shipment_id (FK → shipments.id, NOT NULL)
- status (VARCHAR(50))
- location (VARCHAR(200))
- notes (TEXT)
- timestamp (TIMESTAMP, DEFAULT NOW())

### 5.5 Payment Management Entities

**payment_methods**
- id (PK, SERIAL)
- name (VARCHAR(50), UNIQUE)
- type (VARCHAR(20), CHECK IN ('credit_card', 'debit_card', 'e_wallet', 'bank_transfer'))
- is_active (BOOLEAN, DEFAULT TRUE)

**payments**
- id (PK, SERIAL)
- order_id (FK → orders.id, UNIQUE, NOT NULL)
- payment_method_id (FK → payment_methods.id)
- amount (DECIMAL(10,2), NOT NULL, CHECK > 0)
- status (VARCHAR(20), CHECK IN ('pending', 'processing', 'completed', 'failed', 'refunded'))
- transaction_id (VARCHAR(100), UNIQUE)
- payment_date (TIMESTAMP)
- created_at (TIMESTAMP)

**payment_transactions**
- id (PK, SERIAL)
- payment_id (FK → payments.id, NOT NULL)
- transaction_type (VARCHAR(20), CHECK IN ('charge', 'refund', 'void'))
- amount (DECIMAL(10,2))
- status (VARCHAR(20))
- gateway_response (JSONB)
- created_at (TIMESTAMP)

**refunds**
- id (PK, SERIAL)
- payment_id (FK → payments.id, NOT NULL)
- amount (DECIMAL(10,2), NOT NULL, CHECK > 0)
- reason (TEXT)
- status (VARCHAR(20), CHECK IN ('pending', 'approved', 'processed', 'rejected'))
- processed_at (TIMESTAMP)
- created_at (TIMESTAMP)

## 6. Shared/Reference Entities

**countries**
- id (PK, SERIAL)
- code (VARCHAR(3), UNIQUE)
- name (VARCHAR(100))

**provinces**
- id (PK, SERIAL)
- country_id (FK → countries.id)
- name (VARCHAR(100))

**cities**
- id (PK, SERIAL)
- province_id (FK → provinces.id)
- name (VARCHAR(100))

## 7. Audit Entities

**audit_logs**
- id (PK, SERIAL)
- table_name (VARCHAR(100))
- record_id (INTEGER)
- action (VARCHAR(10), CHECK IN ('INSERT', 'UPDATE', 'DELETE'))
- user_id (INTEGER)
- old_values (JSONB)
- new_values (JSONB)
- timestamp (TIMESTAMP, DEFAULT NOW())

**data_change_logs**
- id (PK, SERIAL)
- entity_type (VARCHAR(100))
- entity_id (INTEGER)
- field_name (VARCHAR(100))
- old_value (TEXT)
- new_value (TEXT)
- changed_by (INTEGER)
- changed_at (TIMESTAMP, DEFAULT NOW())

