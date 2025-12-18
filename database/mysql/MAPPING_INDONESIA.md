# Mapping Nama Tabel dan Kolom - Bahasa Indonesia

## File yang Tersedia

- **`complete_database_indonesia.sql`** - Database lengkap dengan nama Bahasa Indonesia
- **`complete_database_mysql.sql`** - Database lengkap dengan nama Bahasa Inggris (original)

## Mapping Tabel

| Bahasa Inggris | Bahasa Indonesia | Keterangan |
|----------------|------------------|------------|
| `shared_countries` | `negara` | Data negara |
| `shared_provinces` | `provinsi` | Data provinsi |
| `shared_cities` | `kota` | Data kota |
| `shared_currencies` | `mata_uang` | Data mata uang |
| `shared_system_configurations` | `konfigurasi` | Konfigurasi sistem |
| `user_users` | `pengguna` | Data pengguna |
| `user_user_profiles` | `profil_pengguna` | Profil pengguna |
| `user_user_roles` | `peran` | Peran pengguna |
| `user_user_role_mapping` | `pengguna_peran` | Mapping pengguna-peran |
| `user_user_sessions` | `sesi` | Session pengguna |
| `product_product_categories` | `kategori` | Kategori produk |
| `product_products` | `produk` | Data produk |
| `product_product_inventory` | `stok` | Stok produk |
| `product_product_images` | `gambar_produk` | Gambar produk |
| `product_product_reviews` | `ulasan` | Ulasan produk |
| `transaction_orders` | `pesanan` | Data pesanan |
| `transaction_order_items` | `item_pesanan` | Item pesanan |
| `transaction_shopping_carts` | `keranjang` | Keranjang belanja |
| `transaction_order_status_history` | `riwayat_status` | Riwayat status pesanan |
| `logistics_warehouses` | `gudang` | Data gudang |
| `logistics_shipments` | `pengiriman` | Data pengiriman |
| `logistics_shipment_tracking` | `pelacakan` | Pelacakan pengiriman |
| `logistics_inventory_movements` | `pergerakan_stok` | Pergerakan stok |
| `payment_payment_methods` | `metode_pembayaran` | Metode pembayaran |
| `payment_payments` | `pembayaran` | Data pembayaran |
| `payment_payment_transactions` | `transaksi_pembayaran` | Transaksi pembayaran |
| `payment_refunds` | `pengembalian_dana` | Pengembalian dana |
| `audit_audit_logs` | `log_audit` | Log audit |
| `audit_data_change_logs` | `log_perubahan_data` | Log perubahan data |

## Mapping Kolom Utama

| Bahasa Inggris | Bahasa Indonesia | Keterangan |
|----------------|------------------|------------|
| `created_at` | `dibuat_pada` | Waktu dibuat |
| `updated_at` | `diperbarui_pada` | Waktu diperbarui |
| `password_hash` | `kata_sandi` | Hash password |
| `email_verified` | `email_terverifikasi` | Status verifikasi email |
| `is_active` | `aktif` | Status aktif |
| `first_name` | `nama_depan` | Nama depan |
| `last_name` | `nama_belakang` | Nama belakang |
| `phone` | `telepon` | Nomor telepon |
| `date_of_birth` | `tanggal_lahir` | Tanggal lahir |
| `address` | `alamat` | Alamat |
| `postal_code` | `kode_pos` | Kode pos |
| `gender` | `jenis_kelamin` | Jenis kelamin |
| `stock_quantity` | `jumlah_stok` | Jumlah stok |
| `reserved_quantity` | `jumlah_dipesan` | Jumlah dipesan |
| `reorder_level` | `batas_pesan_ulang` | Batas pesan ulang |
| `available_quantity` | `jumlah_tersedia` | Jumlah tersedia |
| `order_number` | `nomor_pesanan` | Nomor pesanan |
| `order_date` | `tanggal_pesanan` | Tanggal pesanan |
| `total_amount` | `total` | Total |
| `subtotal` | `subtotal` | Subtotal |
| `tax_amount` | `pajak` | Pajak |
| `shipping_amount` | `ongkir` | Ongkir |
| `discount_amount` | `diskon` | Diskon |
| `shipping_address` | `alamat_pengiriman` | Alamat pengiriman |
| `billing_address` | `alamat_tagih` | Alamat tagih |
| `customer_id` | `pelanggan_id` | ID pelanggan |
| `user_id` | `pengguna_id` | ID pengguna |
| `product_id` | `produk_id` | ID produk |
| `order_id` | `pesanan_id` | ID pesanan |
| `category_id` | `kategori_id` | ID kategori |
| `price` | `harga` | Harga |
| `quantity` | `jumlah` | Jumlah |
| `status` | `status` | Status |
| `name` | `nama` | Nama |
| `description` | `deskripsi` | Deskripsi |
| `email` | `email` | Email (tetap) |
| `username` | `username` | Username (tetap) |

## Mapping Functions & Procedures

| Bahasa Inggris | Bahasa Indonesia |
|----------------|------------------|
| `user_create_user()` | `buat_pengguna()` |
| `user_get_user()` | `ambil_pengguna()` |
| `user_update_user()` | `perbarui_pengguna()` |
| `user_delete_user()` | `hapus_pengguna()` |
| `product_create_product()` | `buat_produk()` |
| `product_update_product()` | `perbarui_produk()` |
| `product_delete_product()` | `hapus_produk()` |
| `transaction_create_order()` | `buat_pesanan()` |
| `transaction_get_user_orders()` | `ambil_pesanan_pelanggan()` |
| `transaction_update_order_status()` | `perbarui_status_pesanan()` |
| `transaction_process_order_payment()` | `proses_pembayaran_pesanan()` |
| `transaction_calculate_order_total()` | `hitung_total_pesanan()` |
| `product_get_product_availability()` | `cek_ketersediaan_produk()` |

## Mapping Views

| Bahasa Inggris | Bahasa Indonesia |
|----------------|------------------|
| `transaction_v_order_summary` | `ringkasan_pesanan` |
| `product_v_product_catalog` | `katalog_produk` |
| `transaction_v_sales_report` | `laporan_penjualan` |

## Mapping Status Values

### Status Pesanan
- `pending` → `menunggu`
- `paid` → `dibayar`
- `processing` → `diproses`
- `shipped` → `dikirim`
- `delivered` → `selesai`
- `cancelled` → `dibatalkan`
- `refunded` → `dikembalikan`

### Status Pengiriman
- `preparing` → `dipersiapkan`
- `shipped` → `dikirim`
- `in_transit` → `dalam_perjalanan`
- `out_for_delivery` → `keluar_untuk_pengiriman`
- `delivered` → `selesai`
- `failed` → `gagal`
- `returned` → `dikembalikan`

### Status Pembayaran
- `pending` → `menunggu`
- `processing` → `diproses`
- `completed` → `selesai`
- `failed` → `gagal`
- `refunded` → `dikembalikan`
- `cancelled` → `dibatalkan`

### Jenis Kelamin
- `male` → `laki-laki`
- `female` → `perempuan`
- `other` → `lainnya`

## Keuntungan Penamaan Bahasa Indonesia

1. **Lebih Mudah Dipahami** - Tim Indonesia lebih mudah memahami struktur database
2. **Lebih Sederhana** - Nama tabel dan kolom lebih pendek dan jelas
3. **Konsisten** - Semua menggunakan Bahasa Indonesia
4. **Mudah Diingat** - Nama yang familiar dalam bahasa sehari-hari

## Cara Penggunaan

```bash
# Import database dengan nama Bahasa Indonesia
mysql -u root -p ecommerce_enterprise < complete_database_indonesia.sql

# Atau import langsung
mysql -u root -p < complete_database_indonesia.sql
```

## Catatan

- Semua fungsi, prosedur, trigger, dan view juga menggunakan nama Bahasa Indonesia
- Seed data menggunakan nama Bahasa Indonesia
- Semua komentar dalam Bahasa Indonesia
- Struktur dan relasi tetap sama, hanya nama yang berubah



