# Laravel API - Enterprise E-Commerce

REST API untuk testing database enterprise menggunakan Laravel dan Postman.

## ⚠️ Penting: Setup Database DULU!

**WAJIB** import database schema **SEBELUM** menjalankan migration Laravel:

```bash
# 1. Import database schema DULU (WAJIB!)
mysql -u root -p ecommerce_enterprise < ../database/mysql/schema_mysql.sql
mysql -u root -p ecommerce_enterprise < ../database/mysql/advanced_features_mysql.sql

# 2. Baru kemudian setup Laravel
cd laravel-api
composer install
cp .env.example .env
# Edit .env dengan database config
php artisan key:generate

# 3. Run migration (hanya untuk Sanctum, cache, jobs)
php artisan migrate
```

## Setup

### 1. Install Dependencies

```bash
composer install
```

### 2. Setup Environment

```bash
# Copy .env.example ke .env
cp .env.example .env

# Edit .env dan set database configuration:
# DB_CONNECTION=mysql
# DB_HOST=127.0.0.1
# DB_PORT=3306
# DB_DATABASE=ecommerce_enterprise
# DB_USERNAME=root
# DB_PASSWORD=your_password

# Generate application key
php artisan key:generate
```

### 3. Import Database Schema (WAJIB!)

```bash
# Pastikan database sudah dibuat dan schema sudah di-import
mysql -u root -p ecommerce_enterprise < ../database/mysql/schema_mysql.sql
mysql -u root -p ecommerce_enterprise < ../database/mysql/advanced_features_mysql.sql

# (Opsional) Import seed data
mysql -u root -p ecommerce_enterprise < ../database/mysql/seed_data_mysql.sql
```

### 4. Run Migration (Hanya untuk Sanctum)

```bash
# Migration hanya akan membuat tabel Sanctum (personal_access_tokens)
# Tabel utama sudah ada dari schema MySQL
php artisan migrate
```

Lihat **MIGRATION_NOTES.md** untuk detail tentang migration.

### 5. Run Server

```bash
php artisan serve
```

Server akan berjalan di `http://localhost:8000`

## API Endpoints

### Authentication

- `POST /api/auth/register` - Register user baru
- `POST /api/auth/login` - Login dan dapatkan token
- `POST /api/auth/logout` - Logout (requires token)

### User Management (requires token)

- `GET /api/users` - Get all users
- `GET /api/users/{id}` - Get user by ID
- `PUT /api/users/{id}` - Update user
- `DELETE /api/users/{id}` - Delete user

### Product Management

- `GET /api/products` - Get all products (public)
- `GET /api/products/{id}` - Get product by ID (public)
- `POST /api/products` - Create product (requires token)
- `PUT /api/products/{id}` - Update product (requires token)
- `DELETE /api/products/{id}` - Delete product (requires token)

### Transaction Management (requires token)

- `GET /api/orders` - Get user orders
- `GET /api/orders/{id}` - Get order by ID
- `POST /api/orders` - Create order
- `PUT /api/orders/{id}` - Update order status
- `DELETE /api/orders/{id}` - Cancel order

## Testing dengan Postman

1. Import file `../postman/postman_collection.json` ke Postman
2. Set environment variable `base_url` = `http://localhost:8000`
3. Register/Login untuk mendapatkan token
4. Token akan otomatis disimpan di environment variable `token`
5. Semua request yang memerlukan auth akan menggunakan token tersebut

Lihat `../postman/POSTMAN_SETUP.md` untuk panduan lengkap.

## Integrasi dengan Database

Semua controllers menggunakan database functions yang sudah dibuat:

- **User CRUD** → `user_create_user()`, `user_update_user()`, `user_delete_user()`
- **Product CRUD** → `product_create_product()`, `product_update_product()`, `product_delete_product()`
- **Order CRUD** → `transaction_create_order()`, `transaction_update_order_status()`

Business logic tetap di database layer, Laravel hanya sebagai API gateway.

## Models

Semua models menggunakan:
- Table names sesuai database: `user_users`, `product_products`, `transaction_orders`
- Connection: `mysql`
- Eloquent relationships sesuai foreign keys

## Troubleshooting

### Error: Table 'users' already exists
- Migration Laravel default sudah dihapus
- Kita menggunakan tabel dari schema MySQL (`user_users`)
- Lihat `MIGRATION_NOTES.md`

### Error: Function tidak ditemukan
- Pastikan `advanced_features_mysql.sql` sudah di-import
- Check: `SHOW FUNCTION STATUS WHERE Db = 'ecommerce_enterprise';`

### Error: 401 Unauthorized
- Pastikan sudah login dan token valid
- Check token di Postman environment variable

### Error: 500 Internal Server Error
- Check database connection di `.env`
- Check Laravel logs: `storage/logs/laravel.log`
- Pastikan schema MySQL sudah di-import

## File Penting

- **MIGRATION_NOTES.md** - Catatan tentang migration Laravel
- **routes/api.php** - API routes
- **app/Http/Controllers/Api/** - API controllers
- **app/Models/** - Eloquent models

## Dokumentasi Lengkap

Lihat dokumentasi di folder `../docs/`:
- `INTEGRASI_LARAVEL.md` - Detail integrasi Laravel
- `QUICK_START_LARAVEL.md` - Quick start guide
- `SETUP_GUIDE_LARAVEL.md` - Setup guide lengkap

---

**Status**: ✅ Siap untuk testing di Postman!
