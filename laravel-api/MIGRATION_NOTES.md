# Catatan Migration Laravel

## ⚠️ Penting: Migration Laravel vs Database Schema

Karena kita sudah memiliki database schema lengkap dari `database/mysql/schema_mysql.sql`, kita **TIDAK PERLU** migration Laravel untuk membuat tabel-tabel utama.

## ✅ Migration yang Diperlukan

Hanya migration berikut yang diperlukan:

1. **0001_01_01_000001_create_cache_table.php** ✅
   - Untuk Laravel cache (opsional, bisa di-skip jika tidak digunakan)

2. **0001_01_01_000002_create_jobs_table.php** ✅
   - Untuk Laravel queue jobs (opsional, bisa di-skip jika tidak digunakan)

3. **2025_12_17_164322_create_personal_access_tokens_table.php** ✅
   - **WAJIB** - Untuk Laravel Sanctum authentication
   - Tabel ini diperlukan untuk API token authentication

## ❌ Migration yang Dihapus

Migration berikut sudah dihapus karena kita sudah punya tabel dari schema MySQL:

- `0001_01_01_000000_create_users_table.php` - ❌ Dihapus (kita punya `user_users`)
- `2025_12_17_164327_create_users_table.php` - ❌ Dihapus
- `2025_12_17_164327_create_products_table.php` - ❌ Dihapus (kita punya `product_products`)
- `2025_12_17_164327_create_orders_table.php` - ❌ Dihapus (kita punya `transaction_orders`)

## 🚀 Setup yang Benar

### 1. Import Database Schema DULU
```bash
# Import schema MySQL (WAJIB dilakukan SEBELUM migration Laravel)
mysql -u root -p ecommerce_enterprise < ../database/mysql/schema_mysql.sql
mysql -u root -p ecommerce_enterprise < ../database/mysql/advanced_features_mysql.sql
```

### 2. Kemudian Run Migration Laravel
```bash
cd laravel-api
php artisan migrate
```

Migration hanya akan membuat:
- `cache` table (opsional)
- `jobs` table (opsional)
- `personal_access_tokens` table (WAJIB untuk Sanctum)

## 🔍 Verifikasi

Setelah migration, pastikan tabel berikut ada:

```sql
-- Tabel dari schema MySQL (sudah ada)
SHOW TABLES LIKE 'user_%';
SHOW TABLES LIKE 'product_%';
SHOW TABLES LIKE 'transaction_%';

-- Tabel dari Laravel migration (baru dibuat)
SHOW TABLES LIKE 'personal_access_tokens';
SHOW TABLES LIKE 'cache';
SHOW TABLES LIKE 'jobs';
```

## ⚠️ Troubleshooting

### Error: Table already exists
- Pastikan migration yang membuat tabel standar Laravel sudah dihapus
- Hanya migration Sanctum yang diperlukan

### Error: Table tidak ditemukan saat query
- Pastikan schema MySQL sudah di-import
- Check apakah Models menggunakan `$table` yang benar (misal: `user_users` bukan `users`)

### Error: Migration failed
- Pastikan database sudah dibuat
- Pastikan user database punya permission CREATE TABLE
- Check `.env` configuration

## 📝 Catatan

- **Models** menggunakan table names dari schema MySQL (`user_users`, `product_products`, dll)
- **Migration Laravel** hanya untuk Laravel internal (cache, jobs, Sanctum tokens)
- **Database schema** sudah lengkap dari `database/mysql/schema_mysql.sql`



