# Integrasi Laravel dengan Database Enterprise

## Overview

Laravel API sudah terintegrasi dengan database MySQL enterprise yang sudah dirancang. Semua controllers menggunakan database functions dan stored procedures yang sudah dibuat sebelumnya.

## Struktur Integrasi

### 1. Models
Semua models menggunakan:
- `protected $table` dengan nama tabel sesuai database (misal: `user_users`, `product_products`)
- `protected $connection = 'mysql'`
- Relasi Eloquent yang sesuai dengan foreign keys di database

### 2. Controllers
Controllers menggunakan database functions untuk operasi CRUD:

#### AuthController
- `register()` - Menggunakan `user_create_user()` function
- `login()` - Standard Laravel authentication dengan `password_hash`
- `logout()` - Sanctum token deletion

#### UserController
- `index()` - Query langsung ke tabel
- `show()` - Query dengan relasi
- `update()` - Menggunakan `user_update_user()` stored procedure
- `destroy()` - Menggunakan `user_delete_user()` stored procedure

#### ProductController
- `index()` - Query dengan filter dan pagination
- `show()` - Query dengan relasi
- `store()` - Menggunakan `product_create_product()` function
- `update()` - Menggunakan `product_update_product()` stored procedure
- `destroy()` - Menggunakan `product_delete_product()` stored procedure

#### OrderController
- `index()` - Query orders user dengan filter
- `show()` - Query order dengan relasi lengkap
- `store()` - Menggunakan `transaction_create_order()` function
- `update()` - Menggunakan `transaction_update_order_status()` stored procedure
- `destroy()` - Cancel order menggunakan stored procedure

### 3. Routes
Routes di `routes/api.php`:
- Public routes: Register, Login, Get Products
- Protected routes (auth:sanctum): Semua CRUD operations

## Database Functions yang Digunakan

### User Management
- `user_create_user(username, email, password_hash)` - Create user
- `user_update_user(user_id, email, is_active)` - Update user
- `user_delete_user(user_id)` - Soft delete user

### Product Management
- `product_create_product(name, slug, description, price, sku, category_id, stock_quantity)` - Create product
- `product_update_product(product_id, name, description, price, stock_quantity)` - Update product
- `product_delete_product(product_id)` - Soft delete product

### Transaction Management
- `transaction_create_order(customer_id, shipping_address, items_json)` - Create order
- `transaction_update_order_status(order_id, status)` - Update order status

## Cara Kerja

1. **Laravel Controller** menerima HTTP request
2. **Validasi** input menggunakan Laravel validation
3. **Call Database Function/Procedure** menggunakan `DB::selectOne()` atau `DB::statement()`
4. **Database Function** menjalankan business logic dan validasi
5. **Return Response** JSON ke client

## Keuntungan Integrasi

1. **Business Logic di Database**: Validasi dan logic tetap di database layer
2. **Consistency**: Semua aplikasi menggunakan fungsi database yang sama
3. **Performance**: Database functions lebih cepat untuk operasi kompleks
4. **Security**: Validasi di database layer lebih aman
5. **Maintainability**: Satu source of truth untuk business logic

## Testing

### 1. Setup Database
```bash
mysql -u root -p ecommerce_enterprise < ../database/schema_mysql.sql
mysql -u root -p ecommerce_enterprise < ../database/advanced_features_mysql.sql
```

### 2. Setup Laravel
```bash
cd laravel-api
cp .env.example .env
# Edit .env dengan database config
php artisan key:generate
php artisan migrate  # Untuk Sanctum tables
```

### 3. Run Server
```bash
php artisan serve
```

### 4. Test dengan Postman
- Import `postman_collection.json`
- Test semua endpoints

## Troubleshooting

### Error: Function tidak ditemukan
- Pastikan `advanced_features_mysql.sql` sudah di-import
- Check function exists: `SHOW FUNCTION STATUS WHERE Db = 'ecommerce_enterprise';`

### Error: Table tidak ditemukan
- Pastikan `schema_mysql.sql` sudah di-import
- Check table exists: `SHOW TABLES FROM ecommerce_enterprise;`

### Error: Authentication failed
- Pastikan User model menggunakan `password_hash` bukan `password`
- Check `getAuthPassword()` method di User model

### Error: JSON parsing error
- Pastikan items JSON format benar untuk `transaction_create_order()`
- Format: `[{"product_id": 1, "quantity": 2}]`

## File Structure

```
laravel-api/
├── app/
│   ├── Http/
│   │   └── Controllers/
│   │       └── Api/
│   │           ├── AuthController.php      ✅ Implemented
│   │           ├── UserController.php      ✅ Implemented
│   │           ├── ProductController.php   ✅ Implemented
│   │           └── OrderController.php     ✅ Implemented
│   └── Models/
│       ├── User.php                        ✅ Updated
│       ├── Product.php                     ✅ Updated
│       ├── Order.php                       ✅ Updated
│       ├── UserProfile.php                 ✅ Created
│       ├── UserRole.php                    ✅ Created
│       ├── ProductCategory.php             ✅ Created
│       ├── ProductInventory.php            ✅ Created
│       ├── OrderItem.php                   ✅ Created
│       └── Payment.php                     ✅ Created
├── routes/
│   └── api.php                             ✅ Created
└── config/
    └── database.php                        (Default Laravel)
```

## Status Integrasi

✅ Models - Semua models sudah dibuat dan dikonfigurasi
✅ Controllers - Semua controllers sudah diimplementasi
✅ Routes - API routes sudah disetup
✅ Authentication - Sanctum sudah dikonfigurasi
✅ Database Functions - Semua menggunakan database functions
✅ Relasi - Eloquent relationships sudah disetup

## Next Steps

1. Test semua endpoints di Postman
2. Add error handling yang lebih baik
3. Add logging untuk debugging
4. Add API documentation (Swagger/OpenAPI)
5. Add unit tests

