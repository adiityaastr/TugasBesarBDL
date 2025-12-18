# Skema Audit & Logging

## 1. Overview

Sistem audit & logging dirancang untuk memenuhi kebutuhan compliance dan keamanan enterprise. Semua perubahan data penting (INSERT, UPDATE, DELETE) dicatat dalam audit logs untuk tracking dan analisis.

## 2. Struktur Audit Schema

### 2.1 Tabel audit_logs
Menyimpan log umum untuk semua operasi data changes.

**Struktur**:
- `id`: Primary key
- `table_name`: Nama tabel yang diubah
- `schema_name`: Schema tempat tabel berada
- `record_id`: ID record yang diubah
- `action`: Jenis operasi (INSERT, UPDATE, DELETE)
- `user_id`: User yang melakukan perubahan
- `old_values`: JSONB berisi nilai lama (untuk UPDATE/DELETE)
- `new_values`: JSONB berisi nilai baru (untuk INSERT/UPDATE)
- `ip_address`: IP address user
- `user_agent`: User agent browser
- `timestamp`: Waktu perubahan

### 2.2 Tabel data_change_logs
Menyimpan log detail perubahan field-level untuk tracking lebih granular.

**Struktur**:
- `id`: Primary key
- `entity_type`: Tipe entity (nama tabel)
- `entity_id`: ID entity
- `field_name`: Nama field yang berubah
- `old_value`: Nilai lama
- `new_value`: Nilai baru
- `changed_by`: User yang melakukan perubahan
- `changed_at`: Waktu perubahan

## 3. Implementasi Triggers

### 3.1 Audit Trigger Function
Function `audit_schema.log_data_changes()` dipanggil oleh trigger untuk mencatat perubahan.

**Cara Kerja**:
1. Trigger dipasang pada tabel kritis (users, orders, payments, products)
2. Setiap INSERT/UPDATE/DELETE memicu trigger
3. Trigger mencatat old_values dan new_values dalam format JSONB
4. Data disimpan ke `audit_logs` table

### 3.2 Tabel yang Dilengkapi Audit Trigger

- `user_schema.users` - Track perubahan user accounts
- `transaction_schema.orders` - Track perubahan orders
- `payment_schema.payments` - Track perubahan payments
- `product_schema.products` - Track perubahan products

## 4. Query Audit Logs

### 4.1 Query Semua Perubahan pada Tabel Tertentu

```sql
SELECT 
    al.timestamp,
    al.action,
    al.record_id,
    u.username,
    al.old_values,
    al.new_values
FROM audit_schema.audit_logs al
LEFT JOIN user_schema.users u ON al.user_id = u.id
WHERE al.table_name = 'orders'
  AND al.schema_name = 'transaction_schema'
ORDER BY al.timestamp DESC;
```

### 4.2 Query Perubahan oleh User Tertentu

```sql
SELECT 
    al.timestamp,
    al.table_name,
    al.action,
    al.record_id,
    al.new_values
FROM audit_schema.audit_logs al
WHERE al.user_id = 1
ORDER BY al.timestamp DESC
LIMIT 100;
```

### 4.3 Query Perubahan dalam Rentang Waktu

```sql
SELECT 
    DATE(al.timestamp) AS change_date,
    al.table_name,
    al.action,
    COUNT(*) AS change_count
FROM audit_schema.audit_logs al
WHERE al.timestamp >= CURRENT_DATE - INTERVAL '7 days'
GROUP BY DATE(al.timestamp), al.table_name, al.action
ORDER BY change_date DESC, al.table_name;
```

### 4.4 Query Detail Perubahan Field Spesifik

```sql
SELECT 
    dcl.changed_at,
    dcl.entity_type,
    dcl.entity_id,
    dcl.field_name,
    dcl.old_value,
    dcl.new_value,
    u.username AS changed_by
FROM audit_schema.data_change_logs dcl
LEFT JOIN user_schema.users u ON dcl.changed_by = u.id
WHERE dcl.entity_type = 'orders'
  AND dcl.field_name = 'status'
ORDER BY dcl.changed_at DESC;
```

## 5. Retention Policy

### 5.1 Data Retention
- **Audit logs**: Disimpan selama 7 tahun (compliance requirement)
- **Data change logs**: Disimpan selama 2 tahun
- **Archive strategy**: Data lama di-archive ke cold storage setelah 1 tahun

### 5.2 Cleanup Script

```sql
-- Archive old audit logs (older than 1 year)
CREATE TABLE audit_schema.audit_logs_archive (LIKE audit_schema.audit_logs INCLUDING ALL);

-- Move old records to archive
INSERT INTO audit_schema.audit_logs_archive
SELECT * FROM audit_schema.audit_logs
WHERE timestamp < CURRENT_DATE - INTERVAL '1 year';

-- Delete archived records
DELETE FROM audit_schema.audit_logs
WHERE timestamp < CURRENT_DATE - INTERVAL '1 year';
```

## 6. Performance Optimization

### 6.1 Indexing Strategy
- Index pada `(table_name, schema_name, record_id)` untuk query cepat per record
- Index pada `(user_id, timestamp)` untuk query per user
- Index pada `timestamp` untuk range queries
- Partitioning berdasarkan timestamp untuk tabel besar

### 6.2 Partitioning (Opsional)

```sql
-- Partition audit_logs by month
CREATE TABLE audit_schema.audit_logs_partitioned (
    LIKE audit_schema.audit_logs INCLUDING ALL
) PARTITION BY RANGE (timestamp);

CREATE TABLE audit_schema.audit_logs_2024_01 
    PARTITION OF audit_schema.audit_logs_partitioned
    FOR VALUES FROM ('2024-01-01') TO ('2024-02-01');
```

## 7. Compliance & Security

### 7.1 Data Protection
- Audit logs tidak dapat diubah atau dihapus oleh user biasa
- Hanya admin dengan permission khusus yang dapat mengakses audit logs
- Audit logs sendiri tidak di-audit untuk menghindari recursive logging

### 7.2 Access Control
- Role-based access untuk audit logs
- Query audit logs memerlukan permission `audit.read`
- Export audit logs memerlukan permission `audit.export`

## 8. Monitoring & Alerts

### 8.1 Alert Conditions
- Banyak perubahan dalam waktu singkat (potential attack)
- Perubahan pada data sensitif (payment amounts, user roles)
- Failed login attempts
- Unusual access patterns

### 8.2 Monitoring Queries

```sql
-- Detect unusual activity (many changes in short time)
SELECT 
    user_id,
    COUNT(*) AS change_count,
    MIN(timestamp) AS first_change,
    MAX(timestamp) AS last_change
FROM audit_schema.audit_logs
WHERE timestamp >= CURRENT_TIMESTAMP - INTERVAL '1 hour'
GROUP BY user_id
HAVING COUNT(*) > 100
ORDER BY change_count DESC;
```

## 9. Integration dengan Application

### 9.1 Application-Level Logging
Aplikasi dapat menambahkan context tambahan ke audit logs melalui:
- User session information
- Request ID untuk tracing
- Business context (order number, transaction ID)

### 9.2 API Endpoints untuk Audit
- `GET /api/audit/logs` - Query audit logs dengan filters
- `GET /api/audit/logs/:id` - Get detail audit log
- `GET /api/audit/export` - Export audit logs (CSV/JSON)

