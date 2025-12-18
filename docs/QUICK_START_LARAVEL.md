# Quick Start - Laravel API

## Setup Cepat (5 menit)

### 1. Install & Setup

```bash
cd laravel-api

# Install dependencies (jika belum)
composer install

# Setup environment
cp .env.example .env
php artisan key:generate

# Edit .env - set database:
# DB_DATABASE=ecommerce_enterprise
# DB_USERNAME=root
# DB_PASSWORD=your_password
```

### 2. Import Database

```bash
# Pastikan database sudah dibuat dan schema sudah di-import
mysql -u root -p ecommerce_enterprise < ../database/schema_mysql.sql
mysql -u root -p ecommerce_enterprise < ../database/advanced_features_mysql.sql
```

### 3. Run Server

```bash
php artisan serve
```

### 4. Test di Postman

1. Import `postman_collection.json`
2. Set `base_url` = `http://localhost:8000`
3. Test endpoints

## File yang Perlu Dibuat/Edit

### Controllers (Sudah dibuat, perlu implementasi)
- `app/Http/Controllers/Api/AuthController.php`
- `app/Http/Controllers/Api/UserController.php`
- `app/Http/Controllers/Api/ProductController.php`
- `app/Http/Controllers/Api/OrderController.php`

### Routes
Edit `routes/api.php` - tambahkan routes untuk API

### Models (Sudah dibuat, perlu update)
- `app/Models/User.php` - Update untuk authentication
- `app/Models/Product.php` - Update table name
- `app/Models/Order.php` - Update table name

## Testing Endpoints

### 1. Register
```
POST http://localhost:8000/api/auth/register
Body: {
    "username": "test",
    "email": "test@test.com",
    "password": "password123"
}
```

### 2. Login
```
POST http://localhost:8000/api/auth/login
Body: {
    "email": "test@test.com",
    "password": "password123"
}
```

### 3. Get Products
```
GET http://localhost:8000/api/products
```

### 4. Create Order (requires token)
```
POST http://localhost:8000/api/orders
Headers: Authorization: Bearer {token}
Body: {
    "shipping_address": "Jl. Test",
    "items": [{"product_id": 1, "quantity": 2}]
}
```

## Status

✅ Laravel installed
✅ Sanctum installed
✅ Controllers created
✅ Models created
⏳ Controllers implementation (perlu dibuat)
⏳ Routes setup (perlu dibuat)
⏳ Postman collection (perlu dibuat)

