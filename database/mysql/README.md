# Database MySQL Scripts

## File SQL yang Tersedia

### 1. `complete_database_mysql.sql` ⭐ **RECOMMENDED**
**File lengkap semua rancangan database dalam 1 file:**
- ✅ Schema Database (CREATE TABLE)
- ✅ Advanced Features (Stored Procedures, Functions, Triggers, Views)
- ✅ CRUD Functions
- ✅ Seed Data (data contoh)

**Cara penggunaan:**
```bash
mysql -u root -p < complete_database_mysql.sql
# atau
mysql -u root -p ecommerce_enterprise < complete_database_mysql.sql
```

### 2. File Terpisah (jika ingin import bertahap)

- `schema_mysql.sql` - Hanya schema (CREATE TABLE)
- `advanced_features_mysql.sql` - Hanya advanced features (functions, procedures, triggers, views)
- `seed_data_mysql.sql` - Hanya seed data

**Cara penggunaan bertahap:**
```bash
# 1. Import schema dulu
mysql -u root -p ecommerce_enterprise < schema_mysql.sql

# 2. Import advanced features
mysql -u root -p ecommerce_enterprise < advanced_features_mysql.sql

# 3. (Opsional) Import seed data
mysql -u root -p ecommerce_enterprise < seed_data_mysql.sql
```

## Rekomendasi

**Gunakan `complete_database_mysql.sql`** untuk setup cepat dan lengkap dalam 1 file.

## Verifikasi Setup

Setelah import, verifikasi dengan:

```sql
-- Check tables
SHOW TABLES;

-- Check functions
SHOW FUNCTION STATUS WHERE Db = 'ecommerce_enterprise';

-- Check procedures
SHOW PROCEDURE STATUS WHERE Db = 'ecommerce_enterprise';

-- Check views
SHOW FULL TABLES WHERE Table_type = 'VIEW';

-- Check triggers
SHOW TRIGGERS;
```

## Testing

Setelah setup, test dengan:
```bash
mysql -u root -p ecommerce_enterprise < ../../testing/test_functions_mysql.sql
```



