# Laravel API - Enterprise E-Commerce

REST API untuk testing database enterprise menggunakan Laravel dan Postman.

## Setup

### 1. Install Dependencies

```bash
cd laravel-api
composer install
```

### 2. Setup Environment

```bash
# Copy .env.example ke .env (jika belum ada)
cp .env.example .env

# Generate application key
php artisan key:generate

# Edit .env file dan set database configuration:
# DB_CONNECTION=mysql
# DB_HOST=127.0.0.1
# DB_PORT=3306
# DB_DATABASE=ecommerce_enterprise
# DB_USERNAME=root
# DB_PASSWORD=your_password
```

### 3. Setup Database

Pastikan database MySQL sudah dibuat dan schema sudah di-import:

```bash
# Import schema MySQL
mysql -u root -p ecommerce_enterprise < ../database/schema_mysql.sql

# Import advanced features
mysql -u root -p ecommerce_enterprise < ../database/advanced_features_mysql.sql

# (Opsional) Import seed data
mysql -u root -p ecommerce_enterprise < ../database/seed_data_mysql.sql
```

### 4. Publish Sanctum

```bash
php artisan vendor:publish --provider="Laravel\Sanctum\SanctumServiceProvider"
php artisan migrate
```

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

### User Management

- `GET /api/users` - Get all users (requires token)
- `GET /api/users/{id}` - Get user by ID (requires token)
- `PUT /api/users/{id}` - Update user (requires token)
- `DELETE /api/users/{id}` - Delete user (requires token)

### Product Management

- `GET /api/products` - Get all products (public)
- `GET /api/products/{id}` - Get product by ID (public)
- `POST /api/products` - Create product (requires token)
- `PUT /api/products/{id}` - Update product (requires token)
- `DELETE /api/products/{id}` - Delete product (requires token)

### Transaction Management

- `GET /api/orders` - Get user orders (requires token)
- `GET /api/orders/{id}` - Get order by ID (requires token)
- `POST /api/orders` - Create order (requires token)
- `PUT /api/orders/{id}` - Update order status (requires token)
- `DELETE /api/orders/{id}` - Cancel order (requires token)

## Testing dengan Postman

1. Import file `postman_collection.json` ke Postman
2. Set environment variable `base_url` = `http://localhost:8000`
3. Register/Login untuk mendapatkan token
4. Token akan otomatis disimpan di environment variable `token`
5. Semua request yang memerlukan auth akan menggunakan token tersebut

## Contoh Request

### Register
```json
POST /api/auth/register
{
    "username": "testuser",
    "email": "test@example.com",
    "password": "password123"
}
```

### Login
```json
POST /api/auth/login
{
    "email": "test@example.com",
    "password": "password123"
}
```

Response:
```json
{
    "token": "1|xxxxxxxxxxxx",
    "user": {
        "id": 1,
        "username": "testuser",
        "email": "test@example.com"
    }
}
```

### Create Order
```json
POST /api/orders
Headers: Authorization: Bearer {token}
{
    "shipping_address": "Jl. Test No. 123",
    "items": [
        {
            "product_id": 1,
            "quantity": 2
        }
    ]
}
```

## Models

Semua models sudah dibuat di `app/Models/`:
- User, UserProfile, UserRole
- Product, ProductCategory, ProductInventory, ProductReview
- Order, OrderItem, OrderStatusHistory
- Payment, PaymentMethod, PaymentTransaction, Refund
- Shipment, ShipmentTracking
- Country, Province, City

## Database Connection

Models menggunakan connection `mysql` dan table names sesuai dengan schema MySQL:
- `user_users` (bukan `users`)
- `product_products` (bukan `products`)
- `transaction_orders` (bukan `orders`)
- dll

Pastikan `config/database.php` sudah dikonfigurasi dengan benar.
