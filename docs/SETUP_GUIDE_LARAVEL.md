# Setup Guide Lengkap - Laravel API untuk Postman Testing

## Prerequisites

- PHP 8.1+
- Composer
- MySQL 8.0+
- Postman

## Step-by-Step Setup

### 1. Install Laravel (Sudah dilakukan)

```bash
cd /home/adit/Documents/TUGAS\ BESAR\ DATABASE
composer create-project laravel/laravel laravel-api
cd laravel-api
composer install
```

### 2. Install Laravel Sanctum (Sudah dilakukan)

```bash
composer require laravel/sanctum
php artisan vendor:publish --provider="Laravel\Sanctum\SanctumServiceProvider"
php artisan migrate
```

### 3. Setup Database Configuration

Edit file `.env`:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=ecommerce_enterprise
DB_USERNAME=root
DB_PASSWORD=your_password
```

### 4. Import Database Schema

```bash
# Pastikan database sudah dibuat
mysql -u root -p -e "CREATE DATABASE IF NOT EXISTS ecommerce_enterprise;"

# Import schema
mysql -u root -p ecommerce_enterprise < ../database/schema_mysql.sql

# Import advanced features
mysql -u root -p ecommerce_enterprise < ../database/advanced_features_mysql.sql

# Import seed data (opsional)
mysql -u root -p ecommerce_enterprise < ../database/seed_data_mysql.sql
```

### 5. Update Models

Models sudah dibuat di `app/Models/`. Pastikan menggunakan:
- `protected $table` dengan nama tabel yang benar (misal: `user_users`, `product_products`)
- `protected $connection = 'mysql'`

### 6. Setup API Routes

Edit `routes/api.php`:

```php
<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\UserController;
use App\Http\Controllers\Api\ProductController;
use App\Http\Controllers\Api\OrderController;
use Illuminate\Support\Facades\Route;

// Public routes
Route::post('/auth/register', [AuthController::class, 'register']);
Route::post('/auth/login', [AuthController::class, 'login']);

// Protected routes
Route::middleware('auth:sanctum')->group(function () {
    // Auth
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    
    // Users
    Route::apiResource('users', UserController::class);
    
    // Products
    Route::apiResource('products', ProductController::class);
    
    // Orders
    Route::apiResource('orders', OrderController::class);
});
```

### 7. Implement Controllers

Lihat file-file controller di `app/Http/Controllers/Api/`:
- `AuthController.php` - Register, Login, Logout
- `UserController.php` - CRUD Users
- `ProductController.php` - CRUD Products
- `OrderController.php` - CRUD Orders

### 8. Update User Model untuk Authentication

Edit `app/Models/User.php`:

```php
public function getAuthPassword()
{
    return $this->password_hash;
}
```

### 9. Run Server

```bash
php artisan serve
```

Server akan berjalan di `http://localhost:8000`

### 10. Test dengan Postman

1. Import `postman_collection.json` ke Postman
2. Set environment variable `base_url` = `http://localhost:8000`
3. Test endpoints

## Quick Start Commands

```bash
# Setup semua sekaligus
cd laravel-api
composer install
cp .env.example .env
php artisan key:generate

# Edit .env dengan database config
# Kemudian:

php artisan vendor:publish --provider="Laravel\Sanctum\SanctumServiceProvider"
php artisan migrate

# Import database
mysql -u root -p ecommerce_enterprise < ../database/schema_mysql.sql
mysql -u root -p ecommerce_enterprise < ../database/advanced_features_mysql.sql

# Run server
php artisan serve
```

## Troubleshooting

### Error: Class not found
```bash
composer dump-autoload
```

### Error: Table doesn't exist
- Pastikan schema sudah di-import
- Check database connection di `.env`

### Error: 419 CSRF Token Mismatch
- Pastikan menggunakan `auth:sanctum` middleware untuk API
- Check `config/sanctum.php`

### Error: SQLSTATE[HY000] [2002] Connection refused
- Check MySQL service running
- Verify database credentials di `.env`

## Next Steps

1. Implement semua controllers
2. Add validation
3. Add error handling
4. Test semua endpoints di Postman
5. Add API documentation

