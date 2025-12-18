# Database Versi Sederhana

## Perbandingan Versi

### Versi Lengkap vs Versi Sederhana

| Aspek | Versi Lengkap | Versi Sederhana |
|-------|---------------|-----------------|
| **Jumlah Tabel** | 20+ tabel | 10 tabel |
| **Modul** | 7 modul (User, Product, Transaction, Logistics, Payment, Audit, Shared) | 5 modul (User, Product, Transaction, Payment, Audit) |
| **Kompleksitas** | Tinggi (warehouse, shipment tracking, refund, dll) | Sedang (core features saja) |
| **Fitur Advanced** | Lengkap | Essential |
| **Ukuran File** | ~45KB | ~15KB |

## Struktur Versi Sederhana

### 1. Modul Pengguna (3 tabel)
- `pengguna` - Data pengguna (simplified, tanpa profile terpisah)
- `peran` - Peran pengguna
- `pengguna_peran` - Mapping pengguna-peran

### 2. Modul Produk (2 tabel)
- `kategori` - Kategori produk
- `produk` - Data produk (dengan stok langsung di tabel produk)

### 3. Modul Transaksi (2 tabel)
- `pesanan` - Data pesanan
- `item_pesanan` - Item dalam pesanan

### 4. Modul Pembayaran (2 tabel)
- `metode_pembayaran` - Metode pembayaran
- `pembayaran` - Data pembayaran

### 5. Modul Audit (1 tabel)
- `log_audit` - Log audit untuk perubahan data

**Total: 10 tabel**

## Fitur yang Dipertahankan

✅ **Normalisasi 3NF** - Tetap menggunakan normalisasi yang baik
✅ **Stored Procedures** - 2 procedures (buat_pesanan, proses_pembayaran)
✅ **Functions** - 2 functions (hitung_total_pesanan, cek_stok_produk)
✅ **Triggers** - 6 triggers (update total, audit logging)
✅ **Views** - 2 views (ringkasan_pesanan, katalog_produk)
✅ **Indexes** - Indexes untuk optimasi query
✅ **Audit Logging** - Log audit untuk pengguna
✅ **Constraints** - Check constraints untuk validasi data

## Fitur yang Disederhanakan/Dihapus

❌ **Logistics Module** - Warehouse, shipment tracking dihapus
❌ **Product Images** - Tabel gambar produk dihapus
❌ **Product Reviews** - Tabel ulasan dihapus
❌ **Shopping Cart** - Keranjang belanja dihapus
❌ **Order Status History** - Riwayat status dihapus
❌ **Payment Transactions** - Transaksi pembayaran detail dihapus
❌ **Refunds** - Pengembalian dana dihapus
❌ **Shared Data** - Negara, provinsi, kota dihapus
❌ **User Profile** - Profil terpisah dihapus (digabung ke tabel pengguna)
❌ **User Sessions** - Session management dihapus
❌ **Inventory Movements** - Pergerakan stok dihapus

## Kapan Menggunakan Versi Sederhana?

✅ Cocok untuk:
- Project kecil-menengah
- Prototype/MVP
- Learning/tutorial
- Requirement yang tidak terlalu kompleks
- Tim kecil

❌ Tidak cocok untuk:
- Enterprise besar
- Multi-warehouse
- Complex logistics
- Advanced reporting
- High volume transactions

## Cara Penggunaan

```bash
# Import versi sederhana
mysql -u root -p ecommerce_enterprise < complete_database_sederhana.sql
```

## Testing

Setelah import, test dengan:

```sql
-- Test function
SELECT hitung_total_pesanan(1);

-- Test stored procedure
CALL buat_pesanan(2, 'Jl. Test No. 123', 
    '[{"produk_id": 1, "jumlah": 2}]', 
    @pesanan_id, @status, @pesan);
SELECT @pesanan_id, @status, @pesan;

-- Test view
SELECT * FROM ringkasan_pesanan;
SELECT * FROM katalog_produk;
```

## File yang Tersedia

- **`complete_database_sederhana.sql`** - Versi sederhana (RECOMMENDED untuk project kecil)
- **`complete_database_indonesia.sql`** - Versi lengkap (untuk enterprise)
- **`complete_database_mysql.sql`** - Versi lengkap Bahasa Inggris



