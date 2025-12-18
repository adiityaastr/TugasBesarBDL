# Tugas Besar Database - Enterprise E-Commerce Platform

Sistem database enterprise-grade untuk aplikasi e-commerce berskala besar dengan arsitektur modular, high availability, dan optimasi performa.

## 📋 Daftar Isi

1. [Struktur Proyek](#struktur-proyek)
2. [Quick Start](#quick-start)
3. [Dokumentasi](#dokumentasi)
4. [Database](#database)
5. [Laravel API](#laravel-api)
6. [Testing](#testing)

## 📁 Struktur Proyek

```
TUGAS BESAR DATABASE/
├── README.md                    # Dokumentasi utama (file ini)
├── STRUCTURE.md                 # Struktur folder lengkap
│
├── database/                     # Scripts Database
│   ├── mysql/                   # Scripts untuk MySQL (yang digunakan)
│   │   ├── schema_mysql.sql
│   │   ├── advanced_features_mysql.sql
│   │   └── seed_data_mysql.sql
│   └── postgresql/              # Scripts untuk PostgreSQL (referensi)
│       ├── schema.sql
│       ├── advanced_features.sql
│       ├── transactions.sql
│       └── seed_data.sql
│
├── docs/                        # Dokumentasi Lengkap
│   ├── 01_ANALISIS_KEBUTUHAN.md
│   ├── 02_ARSITEKTUR_DATABASE.md
│   ├── 03_ERD_ENTERPRISE.md
│   ├── 04_NORMALISASI_MODUL.md
│   ├── 05_AUDIT_LOGGING.md
│   ├── 06_OPTIMASI_PERFORMA.md
│   ├── 07_DOKUMENTASI_ENTERPRISE.md
│   ├── 08_INTEGRASI_DATABASE.md
│   ├── TESTING.md               # Testing PostgreSQL
│   ├── TESTING_MYSQL.md         # Testing MySQL
│   ├── INTEGRASI_LARAVEL.md     # Integrasi Laravel
│   ├── QUICK_START_LARAVEL.md   # Quick start Laravel
│   └── SETUP_GUIDE_LARAVEL.md   # Setup guide Laravel
│
├── testing/                     # File Testing
│   ├── test_functions.sql       # Testing PostgreSQL
│   ├── test_functions_mysql.sql # Testing MySQL
│   └── example_queries.sql      # Contoh query kritis
│
├── postman/                     # Postman Collection
│   ├── postman_collection.json   # Collection untuk testing API
│   └── POSTMAN_SETUP.md         # Panduan setup Postman
│
└── laravel-api/                 # Laravel API Application
    ├── app/                     # Application code
    ├── routes/                  # Routes
    ├── README.md                # Dokumentasi Laravel API
    └── [Other Laravel files]
```

## 🚀 Quick Start

### 1. Setup Database MySQL

```bash
# Buat database
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS ecommerce_enterprise;"

# Import schema
mysql -u root -p ecommerce_enterprise < database/mysql/schema_mysql.sql

# Import advanced features
mysql -u root -p ecommerce_enterprise < database/mysql/advanced_features_mysql.sql

# (Opsional) Import seed data
mysql -u root -p ecommerce_enterprise < database/mysql/seed_data_mysql.sql
```

### 2. Testing Database

```bash
# Run test functions
mysql -u root -p ecommerce_enterprise < testing/test_functions_mysql.sql
```

### 3. Setup Laravel API

```bash
cd laravel-api

# Install dependencies
composer install

# Setup environment
cp .env.example .env

# Edit .env - set database configuration:
# DB_CONNECTION=mysql
# DB_HOST=127.0.0.1
# DB_PORT=3306
# DB_DATABASE=ecommerce_enterprise
# DB_USERNAME=root
# DB_PASSWORD=your_password

# Generate key
php artisan key:generate

# Migrate Sanctum tables
php artisan migrate

# Run server
php artisan serve
```

### 4. Testing API dengan Postman

1. Import `postman/postman_collection.json` ke Postman
2. Set environment variable `base_url` = `http://localhost:8000`
3. Test endpoints (Register → Login → CRUD operations)

## 📚 Dokumentasi

### Dokumentasi Utama
- **STRUCTURE.md** - Struktur folder lengkap
- **docs/01_ANALISIS_KEBUTUHAN.md** - Analisis kebutuhan enterprise
- **docs/02_ARSITEKTUR_DATABASE.md** - Arsitektur database
- **docs/03_ERD_ENTERPRISE.md** - ERD dan Domain-Driven Design
- **docs/04_NORMALISASI_MODUL.md** - Normalisasi dan pembagian modul
- **docs/05_AUDIT_LOGGING.md** - Skema audit & logging
- **docs/06_OPTIMASI_PERFORMA.md** - Optimasi & analisis performa
- **docs/07_DOKUMENTASI_ENTERPRISE.md** - Dokumentasi enterprise level
- **docs/08_INTEGRASI_DATABASE.md** - Integrasi database dengan aplikasi

### Dokumentasi Testing
- **docs/TESTING.md** - Panduan testing PostgreSQL
- **docs/TESTING_MYSQL.md** - Panduan testing MySQL
- **testing/test_functions_mysql.sql** - Script testing lengkap
- **testing/example_queries.sql** - Contoh query kritis

### Dokumentasi Laravel API
- **laravel-api/README.md** - Dokumentasi Laravel API
- **docs/INTEGRASI_LARAVEL.md** - Detail integrasi Laravel dengan database
- **docs/QUICK_START_LARAVEL.md** - Quick start Laravel
- **docs/SETUP_GUIDE_LARAVEL.md** - Setup guide lengkap Laravel
- **postman/POSTMAN_SETUP.md** - Panduan setup Postman

## 🗄️ Database

### Modul Database (7 Schemas)

1. **User Management** (`user_*` tables)
   - Users, Profiles, Roles, Sessions

2. **Product Management** (`product_*` tables)
   - Products, Categories, Inventory, Reviews

3. **Transaction Management** (`transaction_*` tables)
   - Orders, Order Items, Shopping Carts

4. **Logistics Management** (`logistics_*` tables)
   - Warehouses, Shipments, Tracking

5. **Payment Management** (`payment_*` tables)
   - Payments, Payment Methods, Transactions, Refunds

6. **Audit** (`audit_*` tables)
   - Audit Logs, Data Change Logs

7. **Shared** (`shared_*` tables)
   - Countries, Provinces, Cities, Currencies

### Database Features

- ✅ **20+ Tables** dengan relasi lengkap
- ✅ **45+ Indexes** untuk optimasi
- ✅ **Stored Procedures** untuk business logic
- ✅ **Functions** untuk operasi kompleks
- ✅ **Triggers** untuk audit logging
- ✅ **Views** untuk data access layer
- ✅ **Materialized Views** untuk performa

## 🌐 Laravel API

### API Endpoints

**Authentication:**
- `POST /api/auth/register` - Register user
- `POST /api/auth/login` - Login
- `POST /api/auth/logout` - Logout

**Users** (requires token):
- `GET /api/users` - List users
- `GET /api/users/{id}` - Get user
- `PUT /api/users/{id}` - Update user
- `DELETE /api/users/{id}` - Delete user

**Products:**
- `GET /api/products` - List products (public)
- `GET /api/products/{id}` - Get product (public)
- `POST /api/products` - Create product (requires token)
- `PUT /api/products/{id}` - Update product (requires token)
- `DELETE /api/products/{id}` - Delete product (requires token)

**Orders** (requires token):
- `GET /api/orders` - List user orders
- `GET /api/orders/{id}` - Get order
- `POST /api/orders` - Create order
- `PUT /api/orders/{id}` - Update order status
- `DELETE /api/orders/{id}` - Cancel order

### Integrasi dengan Database

Semua controllers menggunakan database functions:
- `user_create_user()`, `user_update_user()`, `user_delete_user()`
- `product_create_product()`, `product_update_product()`, `product_delete_product()`
- `transaction_create_order()`, `transaction_update_order_status()`

## 🧪 Testing

### Testing Database

```bash
# MySQL
mysql -u root -p ecommerce_enterprise < testing/test_functions_mysql.sql

# PostgreSQL (jika menggunakan)
psql -U postgres -d ecommerce_enterprise -f testing/test_functions.sql
```

### Testing API dengan Postman

1. Import `postman/postman_collection.json`
2. Setup environment dengan `base_url`
3. Register → Login → Test endpoints

Lihat **docs/TESTING_MYSQL.md** untuk panduan lengkap.

## 📊 Statistik Proyek

- **Total Tables**: 20+ tables
- **Total Schemas**: 7 schemas (modular)
- **Total Indexes**: 45+ indexes
- **Stored Procedures**: 1
- **Functions**: 2+
- **Triggers**: 5+
- **Views**: 4 (3 regular + 1 materialized)
- **API Endpoints**: 15+

## ✅ Checklist Requirements

- [x] Analisis kebutuhan (5 modul, 5 fungsional, 5 non-fungsional)
- [x] Arsitektur database enterprise
- [x] ERD dengan 10+ entitas (DDD, bounded context)
- [x] Normalisasi hingga 3NF
- [x] Physical schema (CREATE TABLE, constraints, indexes)
- [x] Advanced features (Stored Procedure, Function, Trigger, View, Transaction)
- [x] Audit & logging module
- [x] Integrasi database dengan aplikasi (Laravel API)
- [x] Optimasi performa (indexing, EXPLAIN ANALYZE)
- [x] Dokumentasi enterprise level lengkap

## 🔗 Quick Links

- **Setup Database**: `database/mysql/schema_mysql.sql`
- **Testing**: `testing/test_functions_mysql.sql`
- **Postman Collection**: `postman/postman_collection.json`
- **Laravel API**: `laravel-api/README.md`

## 📞 Support

Untuk pertanyaan atau issues, lihat dokumentasi di folder `docs/`.

---

**Dibuat dengan ❤️ untuk Tugas Besar Database**

**Status**: ✅ Siap untuk testing dan presentasi
