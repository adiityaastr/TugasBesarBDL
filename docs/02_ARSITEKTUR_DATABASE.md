# Arsitektur Database Enterprise

## 1. Overview Arsitektur

Sistem menggunakan arsitektur database enterprise dengan pendekatan modular dan terdistribusi untuk mendukung skalabilitas dan high availability.

## 2. Komponen Arsitektur

### 2.1 Pusat Data (Main Database)
- **Database Engine**: PostgreSQL 15+
- **Nama Database**: `ecommerce_enterprise`
- **Fungsi**: 
  - Menyimpan semua data utama aplikasi
  - Centralized transaction management
  - Master database untuk replication

### 2.2 Master-Slave Replication
- **Master Database**: 
  - Menangani semua write operations
  - Primary transaction processing
  - Location: Primary Data Center
  
- **Slave Database (Read Replica)**:
  - Menangani read operations untuk distribusi beban
  - Backup otomatis dari master
  - Location: Secondary Data Center
  - **Replication Method**: Streaming Replication (PostgreSQL)

### 2.3 Database Sharding (Horizontal Partitioning)
- **Sharding Strategy**: Shard berdasarkan `user_id` (customer_id)
- **Shard Count**: 4 shards (dapat di-scale sesuai kebutuhan)
- **Shard Key**: Hash dari `customer_id`
- **Tabel yang di-shard**: 
  - `orders` (berdasarkan customer_id)
  - `order_items` (berdasarkan order_id yang terkait customer)
  - `payments` (berdasarkan customer_id)

### 2.4 Integrasi API dengan Sistem Eksternal

#### 2.4.1 Payment Gateway Integration
- **Provider**: Multiple (Stripe, Midtrans, dll)
- **Method**: REST API
- **Authentication**: API Key + OAuth 2.0
- **Data Flow**: 
  ```
  Application → Payment Service → Payment Gateway API → Database
  ```

#### 2.4.2 Shipping Provider Integration
- **Provider**: JNE, J&T, SiCepat, dll
- **Method**: REST API
- **Data Flow**:
  ```
  Application → Logistics Service → Shipping API → Database
  ```

#### 2.4.3 Notification Service Integration
- **Provider**: Email Service (SMTP), SMS Gateway, Push Notification
- **Method**: Message Queue (RabbitMQ/Redis)
- **Data Flow**:
  ```
  Database Trigger → Event Queue → Notification Service → External APIs
  ```

## 3. Struktur Modul Database

### 3.1 Modul Pengguna (user_module)
- **Schema**: `user_schema`
- **Tabel**: 
  - users
  - user_profiles
  - user_roles
  - user_sessions
  - user_permissions

### 3.2 Modul Produk (product_module)
- **Schema**: `product_schema`
- **Tabel**:
  - products
  - product_categories
  - product_inventory
  - product_reviews
  - product_images

### 3.3 Modul Transaksi (transaction_module)
- **Schema**: `transaction_schema`
- **Tabel**:
  - orders
  - order_items
  - shopping_carts
  - order_status_history

### 3.4 Modul Logistik (logistics_module)
- **Schema**: `logistics_schema`
- **Tabel**:
  - warehouses
  - shipments
  - shipment_tracking
  - inventory_movements

### 3.5 Modul Pembayaran (payment_module)
- **Schema**: `payment_schema`
- **Tabel**:
  - payments
  - payment_methods
  - payment_transactions
  - refunds

### 3.6 Modul Audit (audit_module)
- **Schema**: `audit_schema`
- **Tabel**:
  - audit_logs
  - data_change_logs

## 4. Shared/Reference Tables

### 4.1 Tabel Referensi Bersama
- **Schema**: `shared_schema`
- **Tabel**:
  - countries
  - provinces
  - cities
  - currencies
  - system_configurations

## 5. Komunikasi Antar Modul

### 5.1 Foreign Key Relationships
- Modul menggunakan foreign key untuk referensi lintas modul
- Contoh: `orders.customer_id` → `users.id`

### 5.2 Event-Driven Communication
- Database triggers mengirim events ke message queue
- Microservices subscribe ke events untuk sinkronisasi

### 5.3 Shared Schema Access
- Semua modul dapat mengakses `shared_schema` untuk data referensi
- Read-only access untuk data referensi

## 6. Diagram Arsitektur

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
│         ├──► Shard 2 (users 25-50%)                         │
│         ├──► Shard 3 (users 50-75%)                         │
│         └──► Shard 4 (users 75-100%)                        │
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

