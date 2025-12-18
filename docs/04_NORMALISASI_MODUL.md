# Normalisasi dan Pembagian Modul

## 1. Normalisasi Database

### 1.1 First Normal Form (1NF)
Semua tabel sudah memenuhi 1NF dengan:
- Setiap kolom memiliki nilai atomic (tidak ada multivalue)
- Tidak ada duplikasi baris
- Setiap baris memiliki primary key unik

**Contoh**: Tabel `orders` sudah dalam 1NF karena setiap kolom memiliki nilai atomic.

### 1.2 Second Normal Form (2NF)
Semua tabel sudah memenuhi 2NF dengan:
- Memenuhi 1NF
- Semua atribut non-key fully dependent pada primary key

**Contoh**: 
- `order_items`: `quantity` dan `price` fully dependent pada kombinasi `(order_id, product_id)`
- `user_profiles`: Semua atribut fully dependent pada `user_id`

### 1.3 Third Normal Form (3NF)
Semua tabel sudah memenuhi 3NF dengan:
- Memenuhi 2NF
- Tidak ada transitive dependency (atribut non-key tidak dependent pada atribut non-key lain)

**Contoh Normalisasi ke 3NF**:

**Sebelum Normalisasi** (Violation):
```
orders (id, customer_id, customer_name, customer_email, order_date, total_amount)
```
Masalah: `customer_name` dan `customer_email` transitive dependent pada `customer_id`, bukan langsung pada `order_id`.

**Setelah Normalisasi** (3NF):
```
orders (id, customer_id, order_date, total_amount)
users (id, username, email, ...)
```
`customer_name` dan `customer_email` dipindah ke tabel `users` dan diakses melalui foreign key.

### 1.4 Boyce-Codd Normal Form (BCNF) - Opsional
Beberapa tabel sudah memenuhi BCNF:
- `products`: Tidak ada overlapping candidate keys
- `payments`: Tidak ada partial dependency

## 2. Pembagian Modul Database

### 2.1 Modul User Management (user_schema)

**Tabel dalam Modul**:
- `users` - Tabel utama pengguna
- `user_profiles` - Profil detail pengguna
- `user_roles` - Role definitions
- `user_role_mapping` - Junction table untuk many-to-many
- `user_sessions` - Session management

**Karakteristik**:
- Independent domain model
- Tidak memiliki foreign key ke modul lain (kecuali shared tables)
- Dapat di-deploy secara terpisah

### 2.2 Modul Product Management (product_schema)

**Tabel dalam Modul**:
- `products` - Katalog produk
- `product_categories` - Kategori produk (self-referencing)
- `product_inventory` - Inventory management
- `product_reviews` - Review produk
- `product_images` - Gambar produk

**Karakteristik**:
- Domain model untuk katalog
- Referensi ke `shared_schema` untuk data referensi
- Foreign key ke modul lain hanya untuk integrasi (order_items → products)

### 2.3 Modul Transaction Management (transaction_schema)

**Tabel dalam Modul**:
- `orders` - Order utama
- `order_items` - Item dalam order
- `shopping_carts` - Shopping cart
- `order_status_history` - History perubahan status

**Karakteristik**:
- Core business logic untuk transaksi
- Foreign key ke `user_schema.users` (customer_id)
- Foreign key ke `product_schema.products` (product_id)
- Foreign key ke `payment_schema.payments` (order_id)

### 2.4 Modul Logistics Management (logistics_schema)

**Tabel dalam Modul**:
- `warehouses` - Warehouse management
- `shipments` - Pengiriman
- `shipment_tracking` - Tracking pengiriman
- `inventory_movements` - Perpindahan inventory

**Karakteristik**:
- Domain model untuk logistics
- Foreign key ke `transaction_schema.orders`
- Foreign key ke `product_schema.products` (untuk inventory movements)

### 2.5 Modul Payment Management (payment_schema)

**Tabel dalam Modul**:
- `payments` - Payment records
- `payment_methods` - Metode pembayaran
- `payment_transactions` - Transaction history
- `refunds` - Refund management

**Karakteristik**:
- Domain model untuk pembayaran
- Foreign key ke `transaction_schema.orders` (1-1 relationship)
- Independent dari modul lain kecuali orders

### 2.6 Modul Audit (audit_schema)

**Tabel dalam Modul**:
- `audit_logs` - General audit logs
- `data_change_logs` - Detailed change logs

**Karakteristik**:
- Cross-cutting concern
- Tidak memiliki foreign key ke modul lain
- Digunakan oleh semua modul untuk logging

### 2.7 Shared Schema (shared_schema)

**Tabel dalam Modul**:
- `countries` - Daftar negara
- `provinces` - Daftar provinsi
- `cities` - Daftar kota
- `currencies` - Mata uang
- `system_configurations` - Konfigurasi sistem

**Karakteristik**:
- Reference data untuk semua modul
- Read-only untuk modul lain (kecuali admin)
- Tidak memiliki foreign key ke modul lain

## 3. Shared Tables / Reference Tables

### 3.1 Tabel Referensi Bersama

**countries**
- Digunakan oleh: user_profiles, warehouses, shipments
- Access: Read-only untuk semua modul

**provinces**
- Digunakan oleh: user_profiles, warehouses
- Access: Read-only

**cities**
- Digunakan oleh: user_profiles, warehouses
- Access: Read-only

**currencies**
- Digunakan oleh: products, orders, payments
- Access: Read-only

**system_configurations**
- Digunakan oleh: Semua modul
- Access: Read untuk semua, Write hanya untuk admin

### 3.2 Tabel yang Di-share Antara Modul

Tidak ada tabel yang benar-benar di-share. Setiap modul memiliki ownership jelas. Komunikasi dilakukan melalui:
- Foreign key relationships
- Event-driven communication
- API calls

## 4. Komunikasi Antar Modul

### 4.1 Foreign Key Relationships

**Pattern**: Modul menggunakan foreign key untuk referensi lintas modul dengan naming convention yang jelas.

**Contoh**:
```sql
-- transaction_schema.orders
customer_id → user_schema.users.id

-- transaction_schema.order_items
product_id → product_schema.products.id

-- payment_schema.payments
order_id → transaction_schema.orders.id

-- logistics_schema.shipments
order_id → transaction_schema.orders.id
```

**Keuntungan**:
- Data integrity terjaga
- Relasi jelas dan ter-dokumentasi
- Database engine dapat enforce constraints

**Keterbatasan**:
- Tight coupling antar modul
- Perlu koordinasi saat schema changes

### 4.2 Event-Driven Communication

**Pattern**: Database triggers mengirim events ke message queue ketika terjadi perubahan data penting.

**Contoh**:
```sql
-- Trigger di transaction_schema.orders
-- Ketika order status berubah menjadi 'paid'
-- Kirim event ke queue: 'order.paid' dengan payload order_id

-- Modul payment subscribe ke event 'order.paid'
-- Modul logistics subscribe ke event 'order.paid'
```

**Keuntungan**:
- Loose coupling antar modul
- Asynchronous processing
- Scalable architecture

### 4.3 API-Based Communication

**Pattern**: Modul berkomunikasi melalui REST API atau GraphQL.

**Contoh**:
```
Transaction Service → Payment Service API → Process Payment
Transaction Service → Logistics Service API → Create Shipment
```

**Keuntungan**:
- Modul dapat di-deploy terpisah
- Technology agnostic
- Easy to version

### 4.4 Shared Kernel Pattern

**Pattern**: Data yang sering digunakan bersama disimpan di shared_schema.

**Contoh**:
- Semua modul mengakses `shared_schema.countries` untuk validasi alamat
- Semua modul mengakses `shared_schema.currencies` untuk format harga

**Keuntungan**:
- Konsistensi data referensi
- Single source of truth
- Mudah maintenance

## 5. Diagram Komunikasi Antar Modul

```
┌─────────────────┐
│  user_schema    │
│  (Independent)  │
└────────┬────────┘
         │ FK: customer_id
         │
         ▼
┌─────────────────┐         ┌─────────────────┐
│transaction_schema│◄────────│ product_schema  │
│                 │  FK:     │                 │
│  - orders       │ product_id│  - products    │
│  - order_items  │          │  - categories   │
└────────┬────────┘          └─────────────────┘
         │ FK: order_id
         │
    ┌────┴────┐
    │         │
    ▼         ▼
┌─────────┐ ┌──────────────┐
│payment_ │ │logistics_    │
│schema   │ │schema        │
│         │ │              │
│payments │ │shipments     │
└─────────┘ └──────────────┘
    │              │
    │              │
    └──────┬───────┘
           │
           ▼
    ┌──────────────┐
    │ shared_schema│
    │ (Reference)  │
    └──────────────┘
           ▲
           │
    ┌──────┴───────┐
    │              │
    ▼              ▼
┌─────────┐  ┌──────────────┐
│audit_   │  │ All Modules  │
│schema   │  │ (Read Access)│
└─────────┘  └──────────────┘
```

## 6. Strategi Integrasi Modul

### 6.1 Synchronous Integration (Foreign Keys)
- Digunakan untuk: Data yang memerlukan immediate consistency
- Contoh: `orders.customer_id` → `users.id`
- Trade-off: Tight coupling, tetapi data integrity terjamin

### 6.2 Asynchronous Integration (Events)
- Digunakan untuk: Operasi yang tidak memerlukan immediate consistency
- Contoh: Order created → Trigger notification service
- Trade-off: Loose coupling, tetapi eventual consistency

### 6.3 API Integration
- Digunakan untuk: Komunikasi dengan external services
- Contoh: Payment gateway, Shipping provider
- Trade-off: Network latency, tetapi flexible dan scalable

