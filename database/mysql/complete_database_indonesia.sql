-- =====================================================
-- DATABASE ENTERPRISE - SETUP LENGKAP
-- Platform E-Commerce - Versi MySQL
-- MySQL 8.0+
-- =====================================================
-- 
-- File ini berisi SEMUA rancangan database lengkap:
-- 1. Schema Database (CREATE TABLE)
-- 2. Advanced Features (Stored Procedures, Functions, Triggers, Views)
-- 3. Seed Data (Data contoh untuk testing)
--
-- Semua nama tabel dan kolom menggunakan Bahasa Indonesia
-- Penamaan lebih sederhana dan mudah dipahami
--
-- Cara penggunaan:
--   mysql -u root -p < complete_database_indonesia.sql
--   atau
--   mysql -u root -p ecommerce_enterprise < complete_database_indonesia.sql
--
-- =====================================================

-- =====================================================
-- BAGIAN 1: BUAT DATABASE
-- =====================================================

CREATE DATABASE IF NOT EXISTS ecommerce_enterprise;
USE ecommerce_enterprise;

-- =====================================================
-- BAGIAN 2: SCHEMA DATABASE (CREATE TABLES)
-- =====================================================

-- =====================================================
-- DATA REFERENSI (Shared)
-- =====================================================

CREATE TABLE negara (
    id INT AUTO_INCREMENT PRIMARY KEY,
    kode VARCHAR(3) UNIQUE NOT NULL,
    nama VARCHAR(100) NOT NULL,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE provinsi (
    id INT AUTO_INCREMENT PRIMARY KEY,
    negara_id INT NOT NULL,
    nama VARCHAR(100) NOT NULL,
    kode VARCHAR(10),
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (negara_id) REFERENCES negara(id) ON DELETE CASCADE
);

CREATE TABLE kota (
    id INT AUTO_INCREMENT PRIMARY KEY,
    provinsi_id INT NOT NULL,
    nama VARCHAR(100) NOT NULL,
    kode_pos VARCHAR(10),
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (provinsi_id) REFERENCES provinsi(id) ON DELETE CASCADE
);

CREATE TABLE mata_uang (
    id INT AUTO_INCREMENT PRIMARY KEY,
    kode VARCHAR(3) UNIQUE NOT NULL,
    nama VARCHAR(50) NOT NULL,
    simbol VARCHAR(10),
    kurs DECIMAL(10,4) DEFAULT 1.0000,
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE konfigurasi (
    id INT AUTO_INCREMENT PRIMARY KEY,
    kunci VARCHAR(100) UNIQUE NOT NULL,
    nilai TEXT,
    deskripsi TEXT,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    diperbarui_oleh INT
);

-- Index untuk tabel referensi
CREATE INDEX idx_provinsi_negara ON provinsi(negara_id);
CREATE INDEX idx_kota_provinsi ON kota(provinsi_id);

-- =====================================================
-- MODUL PENGGUNA
-- =====================================================

CREATE TABLE pengguna (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    kata_sandi VARCHAR(255) NOT NULL,
    aktif BOOLEAN DEFAULT TRUE,
    email_terverifikasi BOOLEAN DEFAULT FALSE,
    login_terakhir TIMESTAMP NULL,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_email_format CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$')
);

CREATE TABLE profil_pengguna (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pengguna_id INT UNIQUE NOT NULL,
    nama_depan VARCHAR(100),
    nama_belakang VARCHAR(100),
    telepon VARCHAR(20),
    tanggal_lahir DATE,
    alamat TEXT,
    kota_id INT,
    kode_pos VARCHAR(10),
    jenis_kelamin ENUM('laki-laki', 'perempuan', 'lainnya'),
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE CASCADE,
    FOREIGN KEY (kota_id) REFERENCES kota(id) ON DELETE SET NULL
);

CREATE TABLE peran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama_peran VARCHAR(50) UNIQUE NOT NULL,
    deskripsi TEXT,
    izin JSON,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE pengguna_peran (
    pengguna_id INT NOT NULL,
    peran_id INT NOT NULL,
    ditetapkan_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ditetapkan_oleh INT,
    PRIMARY KEY (pengguna_id, peran_id),
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE CASCADE,
    FOREIGN KEY (peran_id) REFERENCES peran(id) ON DELETE CASCADE,
    FOREIGN KEY (ditetapkan_oleh) REFERENCES pengguna(id) ON DELETE SET NULL
);

CREATE TABLE sesi (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pengguna_id INT NOT NULL,
    token VARCHAR(255) UNIQUE NOT NULL,
    ip_address VARCHAR(45),
    user_agent TEXT,
    berakhir_pada TIMESTAMP NOT NULL,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE CASCADE,
    CONSTRAINT chk_expires_future CHECK (berakhir_pada > dibuat_pada)
);

-- Index untuk tabel pengguna
CREATE INDEX idx_pengguna_email ON pengguna(email);
CREATE INDEX idx_pengguna_username ON pengguna(username);
CREATE INDEX idx_profil_pengguna_id ON profil_pengguna(pengguna_id);
CREATE INDEX idx_profil_kota ON profil_pengguna(kota_id);
CREATE INDEX idx_pengguna_peran_pengguna ON pengguna_peran(pengguna_id);
CREATE INDEX idx_pengguna_peran_peran ON pengguna_peran(peran_id);
CREATE INDEX idx_sesi_pengguna ON sesi(pengguna_id);
CREATE INDEX idx_sesi_token ON sesi(token);
CREATE INDEX idx_sesi_berakhir ON sesi(berakhir_pada);

-- =====================================================
-- MODUL PRODUK
-- =====================================================

CREATE TABLE kategori (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    slug VARCHAR(100) UNIQUE NOT NULL,
    induk_id INT,
    deskripsi TEXT,
    url_gambar VARCHAR(255),
    aktif BOOLEAN DEFAULT TRUE,
    urutan INT DEFAULT 0,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (induk_id) REFERENCES kategori(id) ON DELETE SET NULL
);

CREATE TABLE produk (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(200) NOT NULL,
    slug VARCHAR(200) UNIQUE NOT NULL,
    deskripsi TEXT,
    deskripsi_singkat VARCHAR(500),
    harga DECIMAL(10,2) NOT NULL,
    harga_banding DECIMAL(10,2),
    sku VARCHAR(50) UNIQUE NOT NULL,
    kategori_id INT NOT NULL,
    berat DECIMAL(8,2),
    dimensi VARCHAR(50),
    aktif BOOLEAN DEFAULT TRUE,
    unggulan BOOLEAN DEFAULT FALSE,
    meta_title VARCHAR(255),
    meta_description TEXT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (kategori_id) REFERENCES kategori(id) ON DELETE RESTRICT,
    CONSTRAINT chk_harga_positif CHECK (harga > 0),
    CONSTRAINT chk_harga_banding CHECK (harga_banding IS NULL OR harga_banding > harga)
);

CREATE TABLE stok (
    id INT AUTO_INCREMENT PRIMARY KEY,
    produk_id INT UNIQUE NOT NULL,
    jumlah_stok INT NOT NULL DEFAULT 0,
    jumlah_dipesan INT NOT NULL DEFAULT 0,
    batas_pesan_ulang INT DEFAULT 10,
    batas_maksimal INT,
    terakhir_restock TIMESTAMP NULL,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE CASCADE,
    CONSTRAINT chk_stok_non_negatif CHECK (jumlah_stok >= 0),
    CONSTRAINT chk_dipesan_non_negatif CHECK (jumlah_dipesan >= 0),
    CONSTRAINT chk_dipesan_kurang_dari_stok CHECK (jumlah_dipesan <= jumlah_stok)
);

-- Tambah kolom generated untuk jumlah_tersedia
ALTER TABLE stok
ADD COLUMN jumlah_tersedia INT GENERATED ALWAYS AS (jumlah_stok - jumlah_dipesan) STORED;

CREATE TABLE gambar_produk (
    id INT AUTO_INCREMENT PRIMARY KEY,
    produk_id INT NOT NULL,
    url_gambar VARCHAR(255) NOT NULL,
    teks_alt VARCHAR(255),
    urutan INT DEFAULT 0,
    utama BOOLEAN DEFAULT FALSE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE CASCADE
);

CREATE TABLE ulasan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    produk_id INT NOT NULL,
    pengguna_id INT NOT NULL,
    rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
    judul VARCHAR(200),
    teks_ulasan TEXT,
    pembelian_terverifikasi BOOLEAN DEFAULT FALSE,
    disetujui BOOLEAN DEFAULT FALSE,
    jumlah_berguna INT DEFAULT 0,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE CASCADE,
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE CASCADE,
    UNIQUE KEY unique_produk_pengguna_ulasan (produk_id, pengguna_id)
);

-- Index untuk tabel produk
CREATE INDEX idx_kategori_induk ON kategori(induk_id);
CREATE INDEX idx_kategori_slug ON kategori(slug);
CREATE INDEX idx_produk_kategori ON produk(kategori_id);
CREATE INDEX idx_produk_slug ON produk(slug);
CREATE INDEX idx_produk_sku ON produk(sku);
CREATE INDEX idx_produk_aktif ON produk(aktif);
CREATE INDEX idx_produk_harga ON produk(harga);
CREATE INDEX idx_stok_produk ON stok(produk_id);
CREATE INDEX idx_stok_jumlah ON stok(jumlah_stok);
CREATE INDEX idx_gambar_produk_id ON gambar_produk(produk_id);
CREATE INDEX idx_ulasan_produk ON ulasan(produk_id);
CREATE INDEX idx_ulasan_pengguna ON ulasan(pengguna_id);
CREATE INDEX idx_ulasan_rating ON ulasan(rating);

-- =====================================================
-- MODUL TRANSAKSI
-- =====================================================

CREATE TABLE pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nomor_pesanan VARCHAR(50) UNIQUE NOT NULL,
    pelanggan_id INT NOT NULL,
    tanggal_pesanan TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    pajak DECIMAL(10,2) DEFAULT 0,
    ongkir DECIMAL(10,2) DEFAULT 0,
    diskon DECIMAL(10,2) DEFAULT 0,
    status ENUM('menunggu', 'dibayar', 'diproses', 'dikirim', 'selesai', 'dibatalkan', 'dikembalikan') NOT NULL DEFAULT 'menunggu',
    alamat_pengiriman TEXT NOT NULL,
    alamat_tagih TEXT,
    kota_pengiriman_id INT,
    catatan TEXT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pelanggan_id) REFERENCES pengguna(id) ON DELETE RESTRICT,
    FOREIGN KEY (kota_pengiriman_id) REFERENCES kota(id) ON DELETE SET NULL,
    CONSTRAINT chk_total_positif CHECK (total >= 0)
);

CREATE TABLE item_pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT NOT NULL,
    produk_id INT NOT NULL,
    jumlah INT NOT NULL,
    harga DECIMAL(10,2) NOT NULL,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE RESTRICT,
    CONSTRAINT chk_jumlah_positif CHECK (jumlah > 0),
    CONSTRAINT chk_harga_positif CHECK (harga > 0)
);

-- Tambah kolom generated untuk subtotal
ALTER TABLE item_pesanan
ADD COLUMN subtotal DECIMAL(10,2) GENERATED ALWAYS AS (jumlah * harga) STORED;

CREATE TABLE keranjang (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pengguna_id INT NOT NULL,
    produk_id INT NOT NULL,
    jumlah INT NOT NULL DEFAULT 1,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE CASCADE,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE CASCADE,
    UNIQUE KEY unique_pengguna_produk (pengguna_id, produk_id),
    CONSTRAINT chk_keranjang_jumlah_positif CHECK (jumlah > 0)
);

CREATE TABLE riwayat_status (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT NOT NULL,
    status VARCHAR(20) NOT NULL,
    catatan TEXT,
    diubah_oleh INT,
    diubah_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE,
    FOREIGN KEY (diubah_oleh) REFERENCES pengguna(id) ON DELETE SET NULL
);

-- Index untuk tabel transaksi
CREATE INDEX idx_pesanan_pelanggan ON pesanan(pelanggan_id);
CREATE INDEX idx_pesanan_nomor ON pesanan(nomor_pesanan);
CREATE INDEX idx_pesanan_status ON pesanan(status);
CREATE INDEX idx_pesanan_tanggal ON pesanan(tanggal_pesanan);
CREATE INDEX idx_pesanan_kota ON pesanan(kota_pengiriman_id);
CREATE INDEX idx_item_pesanan_id ON item_pesanan(pesanan_id);
CREATE INDEX idx_item_produk ON item_pesanan(produk_id);
CREATE INDEX idx_keranjang_pengguna ON keranjang(pengguna_id);
CREATE INDEX idx_keranjang_produk ON keranjang(produk_id);
CREATE INDEX idx_riwayat_pesanan ON riwayat_status(pesanan_id);
CREATE INDEX idx_riwayat_status ON riwayat_status(status);

-- =====================================================
-- MODUL LOGISTIK
-- =====================================================

CREATE TABLE gudang (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    kode VARCHAR(20) UNIQUE NOT NULL,
    alamat TEXT NOT NULL,
    kota_id INT,
    telepon VARCHAR(20),
    email VARCHAR(100),
    kapasitas INT,
    kapasitas_sekarang INT DEFAULT 0,
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (kota_id) REFERENCES kota(id) ON DELETE SET NULL,
    CONSTRAINT chk_kapasitas CHECK (kapasitas_sekarang <= kapasitas OR kapasitas IS NULL)
);

CREATE TABLE pengiriman (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT NOT NULL,
    gudang_id INT,
    nomor_resi VARCHAR(100) UNIQUE NOT NULL,
    metode_pengiriman VARCHAR(50),
    kurir VARCHAR(50),
    status ENUM('dipersiapkan', 'dikirim', 'dalam_perjalanan', 'keluar_untuk_pengiriman', 'selesai', 'gagal', 'dikembalikan') NOT NULL DEFAULT 'dipersiapkan',
    dikirim_pada TIMESTAMP NULL,
    estimasi_tiba DATE,
    tiba_pada TIMESTAMP NULL,
    biaya_pengiriman DECIMAL(10,2),
    nama_penerima VARCHAR(100),
    telepon_penerima VARCHAR(20),
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE RESTRICT,
    FOREIGN KEY (gudang_id) REFERENCES gudang(id) ON DELETE SET NULL
);

CREATE TABLE pelacakan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pengiriman_id INT NOT NULL,
    status VARCHAR(50) NOT NULL,
    lokasi VARCHAR(200),
    catatan TEXT,
    waktu TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pengiriman_id) REFERENCES pengiriman(id) ON DELETE CASCADE
);

CREATE TABLE pergerakan_stok (
    id INT AUTO_INCREMENT PRIMARY KEY,
    gudang_id INT NOT NULL,
    produk_id INT NOT NULL,
    jenis ENUM('masuk', 'keluar', 'transfer', 'penyesuaian') NOT NULL,
    jumlah INT NOT NULL,
    tipe_referensi VARCHAR(50),
    referensi_id INT,
    catatan TEXT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (gudang_id) REFERENCES gudang(id) ON DELETE RESTRICT,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE RESTRICT,
    CONSTRAINT chk_pergerakan_jumlah CHECK (jumlah != 0)
);

-- Index untuk tabel logistik
CREATE INDEX idx_gudang_kota ON gudang(kota_id);
CREATE INDEX idx_gudang_kode ON gudang(kode);
CREATE INDEX idx_pengiriman_pesanan ON pengiriman(pesanan_id);
CREATE INDEX idx_pengiriman_gudang ON pengiriman(gudang_id);
CREATE INDEX idx_pengiriman_resi ON pengiriman(nomor_resi);
CREATE INDEX idx_pengiriman_status ON pengiriman(status);
CREATE INDEX idx_pelacakan_pengiriman ON pelacakan(pengiriman_id);
CREATE INDEX idx_pergerakan_gudang ON pergerakan_stok(gudang_id);
CREATE INDEX idx_pergerakan_produk ON pergerakan_stok(produk_id);
CREATE INDEX idx_pergerakan_jenis ON pergerakan_stok(jenis);

-- =====================================================
-- MODUL PEMBAYARAN
-- =====================================================

CREATE TABLE metode_pembayaran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(50) UNIQUE NOT NULL,
    tipe ENUM('kartu_kredit', 'kartu_debit', 'e_wallet', 'transfer_bank', 'cod') NOT NULL,
    penyedia VARCHAR(50),
    konfigurasi JSON,
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE pembayaran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT UNIQUE NOT NULL,
    metode_pembayaran_id INT,
    jumlah DECIMAL(10,2) NOT NULL,
    status ENUM('menunggu', 'diproses', 'selesai', 'gagal', 'dikembalikan', 'dibatalkan') NOT NULL DEFAULT 'menunggu',
    id_transaksi VARCHAR(100) UNIQUE,
    id_transaksi_gateway VARCHAR(100),
    tanggal_pembayaran TIMESTAMP NULL,
    alasan_gagal TEXT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE RESTRICT,
    FOREIGN KEY (metode_pembayaran_id) REFERENCES metode_pembayaran(id) ON DELETE SET NULL,
    CONSTRAINT chk_jumlah_pembayaran_positif CHECK (jumlah > 0)
);

CREATE TABLE transaksi_pembayaran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pembayaran_id INT NOT NULL,
    tipe_transaksi ENUM('charge', 'refund', 'void', 'capture') NOT NULL,
    jumlah DECIMAL(10,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    respon_gateway JSON,
    pesan_error TEXT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pembayaran_id) REFERENCES pembayaran(id) ON DELETE CASCADE,
    CONSTRAINT chk_jumlah_transaksi_positif CHECK (jumlah > 0)
);

CREATE TABLE pengembalian_dana (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pembayaran_id INT NOT NULL,
    jumlah DECIMAL(10,2) NOT NULL,
    alasan TEXT,
    status ENUM('menunggu', 'disetujui', 'diproses', 'ditolak') NOT NULL DEFAULT 'menunggu',
    diproses_pada TIMESTAMP NULL,
    diproses_oleh INT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pembayaran_id) REFERENCES pembayaran(id) ON DELETE RESTRICT,
    FOREIGN KEY (diproses_oleh) REFERENCES pengguna(id) ON DELETE SET NULL,
    CONSTRAINT chk_jumlah_pengembalian_positif CHECK (jumlah > 0)
);

-- Index untuk tabel pembayaran
CREATE INDEX idx_pembayaran_pesanan ON pembayaran(pesanan_id);
CREATE INDEX idx_pembayaran_metode ON pembayaran(metode_pembayaran_id);
CREATE INDEX idx_pembayaran_status ON pembayaran(status);
CREATE INDEX idx_pembayaran_transaksi ON pembayaran(id_transaksi);
CREATE INDEX idx_transaksi_pembayaran_id ON transaksi_pembayaran(pembayaran_id);
CREATE INDEX idx_transaksi_tipe ON transaksi_pembayaran(tipe_transaksi);
CREATE INDEX idx_pengembalian_pembayaran ON pengembalian_dana(pembayaran_id);
CREATE INDEX idx_pengembalian_status ON pengembalian_dana(status);

-- =====================================================
-- MODUL AUDIT
-- =====================================================

CREATE TABLE log_audit (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama_tabel VARCHAR(100) NOT NULL,
    nama_schema VARCHAR(100) NOT NULL,
    id_record INT,
    aksi ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    pengguna_id INT,
    nilai_lama JSON,
    nilai_baru JSON,
    ip_address VARCHAR(45),
    user_agent TEXT,
    waktu TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE SET NULL
);

CREATE TABLE log_perubahan_data (
    id INT AUTO_INCREMENT PRIMARY KEY,
    tipe_entitas VARCHAR(100) NOT NULL,
    id_entitas INT NOT NULL,
    nama_field VARCHAR(100) NOT NULL,
    nilai_lama TEXT,
    nilai_baru TEXT,
    diubah_oleh INT,
    diubah_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (diubah_oleh) REFERENCES pengguna(id) ON DELETE SET NULL
);

-- Index untuk tabel audit
CREATE INDEX idx_log_audit_tabel ON log_audit(nama_tabel, nama_schema);
CREATE INDEX idx_log_audit_record ON log_audit(id_record);
CREATE INDEX idx_log_audit_pengguna ON log_audit(pengguna_id);
CREATE INDEX idx_log_audit_waktu ON log_audit(waktu);
CREATE INDEX idx_log_perubahan_entitas ON log_perubahan_data(tipe_entitas, id_entitas);
CREATE INDEX idx_log_perubahan_oleh ON log_perubahan_data(diubah_oleh);
CREATE INDEX idx_log_perubahan_pada ON log_perubahan_data(diubah_pada);

-- =====================================================
-- BAGIAN 3: FITUR DATABASE LANJUTAN
-- =====================================================
-- Stored Procedures, Functions, Triggers, Views, CRUD Functions
-- =====================================================

DELIMITER //

-- =====================================================
-- 1. STORED PROCEDURE
-- =====================================================

-- Stored Procedure: Proses Pembayaran Pesanan
CREATE PROCEDURE proses_pembayaran_pesanan(
    IN p_pesanan_id INT,
    IN p_metode_pembayaran_id INT,
    IN p_jumlah DECIMAL(10,2),
    IN p_id_transaksi VARCHAR(100),
    OUT p_status_hasil VARCHAR(20),
    OUT p_pesan_hasil TEXT
)
BEGIN
    DECLARE v_total_pesanan DECIMAL(10,2);
    DECLARE v_status_pesanan VARCHAR(20);
    DECLARE v_pembayaran_id INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status_hasil = 'ERROR';
        SET p_pesan_hasil = CONCAT('Error: ', SQLERRM);
    END;
    
    START TRANSACTION;
    
    -- Validasi pesanan exists dan status
    SELECT total, status INTO v_total_pesanan, v_status_pesanan
    FROM pesanan
    WHERE id = p_pesanan_id;
    
    IF v_total_pesanan IS NULL THEN
        SET p_status_hasil = 'ERROR';
        SET p_pesan_hasil = 'Pesanan tidak ditemukan';
        ROLLBACK;
        LEAVE proc_label;
    END IF;
    
    IF v_status_pesanan != 'menunggu' THEN
        SET p_status_hasil = 'ERROR';
        SET p_pesan_hasil = 'Pesanan sudah diproses atau dibatalkan';
        ROLLBACK;
        LEAVE proc_label;
    END IF;
    
    -- Validasi jumlah
    IF p_jumlah != v_total_pesanan THEN
        SET p_status_hasil = 'ERROR';
        SET p_pesan_hasil = 'Jumlah pembayaran tidak sesuai dengan total pesanan';
        ROLLBACK;
        LEAVE proc_label;
    END IF;
    
    -- Buat record pembayaran
    INSERT INTO pembayaran (
        pesanan_id,
        metode_pembayaran_id,
        jumlah,
        status,
        id_transaksi
    ) VALUES (
        p_pesanan_id,
        p_metode_pembayaran_id,
        p_jumlah,
        'diproses',
        p_id_transaksi
    );
    
    SET v_pembayaran_id = LAST_INSERT_ID();
    
    -- Buat transaksi pembayaran
    INSERT INTO transaksi_pembayaran (
        pembayaran_id,
        tipe_transaksi,
        jumlah,
        status,
        respon_gateway
    ) VALUES (
        v_pembayaran_id,
        'charge',
        p_jumlah,
        'diproses',
        JSON_OBJECT('id_transaksi', p_id_transaksi)
    );
    
    -- Update status pesanan
    UPDATE pesanan
    SET status = 'dibayar',
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = p_pesanan_id;
    
    -- Log perubahan status
    INSERT INTO riwayat_status (
        pesanan_id,
        status,
        catatan
    ) VALUES (
        p_pesanan_id,
        'dibayar',
        'Pembayaran diproses via stored procedure'
    );
    
    -- Reserve inventory
    UPDATE stok s
    INNER JOIN item_pesanan ip ON s.produk_id = ip.produk_id
    SET s.jumlah_dipesan = s.jumlah_dipesan + ip.jumlah,
        s.diperbarui_pada = CURRENT_TIMESTAMP
    WHERE ip.pesanan_id = p_pesanan_id;
    
    SET p_status_hasil = 'SUCCESS';
    SET p_pesan_hasil = CONCAT('Pembayaran berhasil diproses. ID Pembayaran: ', v_pembayaran_id);
    
    COMMIT;
    
    proc_label: BEGIN END;
END //

-- =====================================================
-- 2. FUNCTIONS
-- =====================================================

-- Function: Hitung Total Pesanan
CREATE FUNCTION hitung_total_pesanan(p_pesanan_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_tarif_pajak DECIMAL(5,4);
    DECLARE v_jumlah_pajak DECIMAL(10,2);
    DECLARE v_jumlah_ongkir DECIMAL(10,2);
    DECLARE v_jumlah_diskon DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);
    
    -- Hitung subtotal dari item pesanan
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM item_pesanan
    WHERE pesanan_id = p_pesanan_id;
    
    -- Ambil tarif pajak dari konfigurasi (default 10%)
    SELECT COALESCE(
        CAST(nilai AS DECIMAL(5,4)),
        0.10
    ) INTO v_tarif_pajak
    FROM konfigurasi
    WHERE kunci = 'tax_rate'
    LIMIT 1;
    
    -- Hitung pajak
    SET v_jumlah_pajak = v_subtotal * v_tarif_pajak;
    
    -- Ambil jumlah ongkir dari pesanan (jika sudah diset)
    SELECT COALESCE(ongkir, 0) INTO v_jumlah_ongkir
    FROM pesanan
    WHERE id = p_pesanan_id;
    
    -- Ambil jumlah diskon dari pesanan
    SELECT COALESCE(diskon, 0) INTO v_jumlah_diskon
    FROM pesanan
    WHERE id = p_pesanan_id;
    
    -- Hitung total
    SET v_total = v_subtotal + v_jumlah_pajak + v_jumlah_ongkir - v_jumlah_diskon;
    
    RETURN GREATEST(v_total, 0);
END //

-- Function: Cek Ketersediaan Produk
CREATE FUNCTION cek_ketersediaan_produk(
    p_produk_id INT,
    p_jumlah INT
)
RETURNS BOOLEAN
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_jumlah_tersedia INT;
    
    SELECT jumlah_tersedia INTO v_jumlah_tersedia
    FROM stok
    WHERE produk_id = p_produk_id;
    
    IF v_jumlah_tersedia IS NULL THEN
        RETURN FALSE;
    END IF;
    
    RETURN v_jumlah_tersedia >= p_jumlah;
END //

-- =====================================================
-- 3. TRIGGERS
-- =====================================================

-- Trigger: Update Total Pesanan saat Item Pesanan Berubah
CREATE TRIGGER update_total_pesanan_setelah_insert
AFTER INSERT ON item_pesanan
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_pesanan_id INT;
    
    SET v_pesanan_id = NEW.pesanan_id;
    
    -- Recalculate subtotal
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM item_pesanan
    WHERE pesanan_id = v_pesanan_id;
    
    -- Update subtotal pesanan dan recalculate total
    UPDATE pesanan
    SET subtotal = v_subtotal,
        total = hitung_total_pesanan(v_pesanan_id),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = v_pesanan_id;
END //

CREATE TRIGGER update_total_pesanan_setelah_update
AFTER UPDATE ON item_pesanan
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_pesanan_id INT;
    
    SET v_pesanan_id = NEW.pesanan_id;
    
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM item_pesanan
    WHERE pesanan_id = v_pesanan_id;
    
    UPDATE pesanan
    SET subtotal = v_subtotal,
        total = hitung_total_pesanan(v_pesanan_id),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = v_pesanan_id;
END //

CREATE TRIGGER update_total_pesanan_setelah_delete
AFTER DELETE ON item_pesanan
FOR EACH ROW
BEGIN
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_pesanan_id INT;
    
    SET v_pesanan_id = OLD.pesanan_id;
    
    SELECT COALESCE(SUM(subtotal), 0) INTO v_subtotal
    FROM item_pesanan
    WHERE pesanan_id = v_pesanan_id;
    
    UPDATE pesanan
    SET subtotal = v_subtotal,
        total = hitung_total_pesanan(v_pesanan_id),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = v_pesanan_id;
END //

-- Trigger: Validasi Stok Sebelum Insert Item Pesanan
CREATE TRIGGER validasi_stok_sebelum_item_pesanan
BEFORE INSERT ON item_pesanan
FOR EACH ROW
BEGIN
    DECLARE v_jumlah_tersedia INT;
    
    -- Cek ketersediaan produk
    SELECT jumlah_tersedia INTO v_jumlah_tersedia
    FROM stok
    WHERE produk_id = NEW.produk_id;
    
    IF v_jumlah_tersedia IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Produk tidak ditemukan atau tidak memiliki stok';
    END IF;
    
    IF v_jumlah_tersedia < NEW.jumlah THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = CONCAT('Stok tidak mencukupi. Tersedia: ', v_jumlah_tersedia, ', Diminta: ', NEW.jumlah);
    END IF;
    
    -- Reserve inventory
    UPDATE stok
    SET jumlah_dipesan = jumlah_dipesan + NEW.jumlah,
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE produk_id = NEW.produk_id;
END //

-- Trigger: Audit Log untuk Perubahan Data
CREATE TRIGGER audit_pengguna_insert
AFTER INSERT ON pengguna
FOR EACH ROW
BEGIN
    INSERT INTO log_audit (
        nama_tabel,
        nama_schema,
        id_record,
        aksi,
        nilai_baru
    ) VALUES (
        'pengguna',
        'user',
        NEW.id,
        'INSERT',
        JSON_OBJECT(
            'id', NEW.id,
            'username', NEW.username,
            'email', NEW.email,
            'aktif', NEW.aktif
        )
    );
END //

CREATE TRIGGER audit_pengguna_update
AFTER UPDATE ON pengguna
FOR EACH ROW
BEGIN
    INSERT INTO log_audit (
        nama_tabel,
        nama_schema,
        id_record,
        aksi,
        nilai_lama,
        nilai_baru
    ) VALUES (
        'pengguna',
        'user',
        NEW.id,
        'UPDATE',
        JSON_OBJECT(
            'id', OLD.id,
            'username', OLD.username,
            'email', OLD.email,
            'aktif', OLD.aktif
        ),
        JSON_OBJECT(
            'id', NEW.id,
            'username', NEW.username,
            'email', NEW.email,
            'aktif', NEW.aktif
        )
    );
END //

CREATE TRIGGER audit_pengguna_delete
AFTER DELETE ON pengguna
FOR EACH ROW
BEGIN
    INSERT INTO log_audit (
        nama_tabel,
        nama_schema,
        id_record,
        aksi,
        nilai_lama
    ) VALUES (
        'pengguna',
        'user',
        OLD.id,
        'DELETE',
        JSON_OBJECT(
            'id', OLD.id,
            'username', OLD.username,
            'email', OLD.email
        )
    );
END //

DELIMITER ;

-- =====================================================
-- 4. VIEWS
-- =====================================================

-- View: Ringkasan Pesanan dengan Detail Pelanggan dan Pembayaran
CREATE OR REPLACE VIEW ringkasan_pesanan AS
SELECT 
    p.id AS pesanan_id,
    p.nomor_pesanan,
    p.tanggal_pesanan,
    p.status AS status_pesanan,
    p.total,
    p.subtotal,
    p.pajak,
    p.ongkir,
    p.diskon,
    pg.id AS pelanggan_id,
    pg.username,
    pg.email,
    CONCAT(COALESCE(pp.nama_depan, ''), ' ', COALESCE(pp.nama_belakang, '')) AS nama_pelanggan,
    pp.telepon AS telepon_pelanggan,
    pb.id AS pembayaran_id,
    pb.status AS status_pembayaran,
    pb.jumlah AS jumlah_pembayaran,
    mp.nama AS metode_pembayaran,
    COUNT(ip.id) AS jumlah_item,
    SUM(ip.jumlah) AS total_item
FROM pesanan p
LEFT JOIN pengguna pg ON p.pelanggan_id = pg.id
LEFT JOIN profil_pengguna pp ON pg.id = pp.pengguna_id
LEFT JOIN pembayaran pb ON p.id = pb.pesanan_id
LEFT JOIN metode_pembayaran mp ON pb.metode_pembayaran_id = mp.id
LEFT JOIN item_pesanan ip ON p.id = ip.pesanan_id
GROUP BY 
    p.id, p.nomor_pesanan, p.tanggal_pesanan, p.status, p.total,
    p.subtotal, p.pajak, p.ongkir, p.diskon,
    pg.id, pg.username, pg.email, pp.nama_depan, pp.nama_belakang, pp.telepon,
    pb.id, pb.status, pb.jumlah, mp.nama;

-- View: Katalog Produk dengan Status Stok
CREATE OR REPLACE VIEW katalog_produk AS
SELECT 
    pr.id AS produk_id,
    pr.nama,
    pr.slug,
    pr.deskripsi,
    pr.harga,
    pr.harga_banding,
    pr.sku,
    k.nama AS nama_kategori,
    k.slug AS slug_kategori,
    s.jumlah_stok,
    s.jumlah_dipesan,
    s.jumlah_tersedia,
    s.batas_pesan_ulang,
    CASE 
        WHEN s.jumlah_tersedia = 0 THEN 'habis'
        WHEN s.jumlah_tersedia <= s.batas_pesan_ulang THEN 'stok_rendah'
        ELSE 'tersedia'
    END AS status_stok,
    pr.aktif,
    pr.unggulan,
    pr.dibuat_pada,
    pr.diperbarui_pada
FROM produk pr
LEFT JOIN kategori k ON pr.kategori_id = k.id
LEFT JOIN stok s ON pr.id = s.produk_id;

-- View: Laporan Penjualan per Produk
CREATE OR REPLACE VIEW laporan_penjualan AS
SELECT 
    pr.id AS produk_id,
    pr.nama AS nama_produk,
    pr.sku,
    k.nama AS nama_kategori,
    COUNT(DISTINCT ip.pesanan_id) AS total_pesanan,
    SUM(ip.jumlah) AS total_terjual,
    SUM(ip.subtotal) AS total_pendapatan,
    AVG(ip.harga) AS harga_rata_rata,
    MIN(p.tanggal_pesanan) AS tanggal_penjualan_pertama,
    MAX(p.tanggal_pesanan) AS tanggal_penjualan_terakhir
FROM produk pr
INNER JOIN item_pesanan ip ON pr.id = ip.produk_id
INNER JOIN pesanan p ON ip.pesanan_id = p.id
LEFT JOIN kategori k ON pr.kategori_id = k.id
WHERE p.status NOT IN ('dibatalkan', 'dikembalikan')
GROUP BY pr.id, pr.nama, pr.sku, k.nama;

-- =====================================================
-- 5. CRUD FUNCTIONS
-- =====================================================

DELIMITER //

-- Fungsi Manajemen Pengguna
CREATE FUNCTION buat_pengguna(
    p_username VARCHAR(50),
    p_email VARCHAR(100),
    p_kata_sandi VARCHAR(255)
)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_pengguna_id INT;
    
    INSERT INTO pengguna (username, email, kata_sandi)
    VALUES (p_username, p_email, p_kata_sandi);
    
    SET v_pengguna_id = LAST_INSERT_ID();
    RETURN v_pengguna_id;
END //

CREATE PROCEDURE ambil_pengguna(IN p_pengguna_id INT)
BEGIN
    SELECT id, username, email, aktif, dibuat_pada
    FROM pengguna
    WHERE id = p_pengguna_id;
END //

CREATE PROCEDURE perbarui_pengguna(
    IN p_pengguna_id INT,
    IN p_email VARCHAR(100),
    IN p_aktif BOOLEAN
)
BEGIN
    UPDATE pengguna
    SET 
        email = COALESCE(p_email, email),
        aktif = COALESCE(p_aktif, aktif),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = p_pengguna_id;
END //

CREATE PROCEDURE hapus_pengguna(IN p_pengguna_id INT)
BEGIN
    UPDATE pengguna
    SET aktif = FALSE,
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = p_pengguna_id;
END //

-- Fungsi Manajemen Produk
CREATE FUNCTION buat_produk(
    p_nama VARCHAR(200),
    p_slug VARCHAR(200),
    p_deskripsi TEXT,
    p_harga DECIMAL(10,2),
    p_sku VARCHAR(50),
    p_kategori_id INT,
    p_jumlah_stok INT
)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_produk_id INT;
    
    INSERT INTO produk (
        nama, slug, deskripsi, harga, sku, kategori_id
    ) VALUES (
        p_nama, p_slug, p_deskripsi, p_harga, p_sku, p_kategori_id
    );
    
    SET v_produk_id = LAST_INSERT_ID();
    
    INSERT INTO stok (
        produk_id, jumlah_stok
    ) VALUES (
        v_produk_id, p_jumlah_stok
    );
    
    RETURN v_produk_id;
END //

CREATE PROCEDURE perbarui_produk(
    IN p_produk_id INT,
    IN p_nama VARCHAR(200),
    IN p_deskripsi TEXT,
    IN p_harga DECIMAL(10,2),
    IN p_jumlah_stok INT
)
BEGIN
    UPDATE produk
    SET 
        nama = COALESCE(p_nama, nama),
        deskripsi = COALESCE(p_deskripsi, deskripsi),
        harga = COALESCE(p_harga, harga),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = p_produk_id;
    
    IF p_jumlah_stok IS NOT NULL THEN
        UPDATE stok
        SET jumlah_stok = p_jumlah_stok,
            diperbarui_pada = CURRENT_TIMESTAMP
        WHERE produk_id = p_produk_id;
    END IF;
END //

CREATE PROCEDURE hapus_produk(IN p_produk_id INT)
BEGIN
    UPDATE produk
    SET aktif = FALSE,
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = p_produk_id;
END //

-- Fungsi Manajemen Transaksi
CREATE FUNCTION buat_pesanan(
    p_pelanggan_id INT,
    p_alamat_pengiriman TEXT,
    p_items JSON
)
RETURNS INT
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_pesanan_id INT;
    DECLARE v_nomor_pesanan VARCHAR(50);
    DECLARE v_jumlah_item INT;
    DECLARE i INT DEFAULT 0;
    DECLARE v_produk_id INT;
    DECLARE v_jumlah INT;
    DECLARE v_harga DECIMAL(10,2);
    
    SET v_nomor_pesanan = CONCAT('ORD-', DATE_FORMAT(NOW(), '%Y%m%d%H%i%s'), '-', p_pelanggan_id);
    
    INSERT INTO pesanan (
        nomor_pesanan, pelanggan_id, alamat_pengiriman, status, total, subtotal
    ) VALUES (
        v_nomor_pesanan, p_pelanggan_id, p_alamat_pengiriman, 'menunggu', 0, 0
    );
    
    SET v_pesanan_id = LAST_INSERT_ID();
    
    -- Parse JSON dan insert item pesanan
    SET v_jumlah_item = JSON_LENGTH(p_items);
    
    WHILE i < v_jumlah_item DO
        SET v_produk_id = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', i, '].produk_id')));
        SET v_jumlah = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', i, '].jumlah')));
        
        SELECT harga INTO v_harga
        FROM produk
        WHERE id = v_produk_id;
        
        INSERT INTO item_pesanan (
            pesanan_id, produk_id, jumlah, harga
        ) VALUES (
            v_pesanan_id, v_produk_id, v_jumlah, v_harga
        );
        
        SET i = i + 1;
    END WHILE;
    
    RETURN v_pesanan_id;
END //

CREATE PROCEDURE ambil_pesanan_pelanggan(
    IN p_pelanggan_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT id AS pesanan_id, nomor_pesanan, tanggal_pesanan, total, status
    FROM pesanan
    WHERE pelanggan_id = p_pelanggan_id
    ORDER BY tanggal_pesanan DESC
    LIMIT p_limit OFFSET p_offset;
END //

CREATE PROCEDURE perbarui_status_pesanan(
    IN p_pesanan_id INT,
    IN p_status VARCHAR(20)
)
BEGIN
    UPDATE pesanan
    SET status = p_status,
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = p_pesanan_id;
    
    INSERT INTO riwayat_status (
        pesanan_id, status
    ) VALUES (
        p_pesanan_id, p_status
    );
END //

DELIMITER ;

-- =====================================================
-- BAGIAN 4: SEED DATA (Data Contoh untuk Testing)
-- =====================================================

-- Insert data referensi
INSERT INTO negara (kode, nama) VALUES
('ID', 'Indonesia'),
('US', 'United States'),
('SG', 'Singapore');

INSERT INTO provinsi (negara_id, nama, kode) VALUES
(1, 'DKI Jakarta', 'JK'),
(1, 'Jawa Barat', 'JB'),
(1, 'Jawa Tengah', 'JT');

INSERT INTO kota (provinsi_id, nama, kode_pos) VALUES
(1, 'Jakarta Pusat', '10110'),
(1, 'Jakarta Selatan', '12110'),
(2, 'Bandung', '40100'),
(3, 'Semarang', '50100');

INSERT INTO mata_uang (kode, nama, simbol, kurs) VALUES
('IDR', 'Indonesian Rupiah', 'Rp', 1.0000),
('USD', 'US Dollar', '$', 15000.0000),
('SGD', 'Singapore Dollar', 'S$', 11000.0000);

INSERT INTO konfigurasi (kunci, nilai, deskripsi) VALUES
('tax_rate', '0.10', 'Pajak 10%'),
('shipping_base_cost', '15000', 'Biaya pengiriman dasar'),
('min_order_amount', '50000', 'Minimum order amount');

-- Insert peran pengguna
INSERT INTO peran (nama_peran, deskripsi, izin) VALUES
('admin', 'Administrator', JSON_OBJECT('all', TRUE)),
('pelanggan', 'Pelanggan', JSON_OBJECT('pesanan', JSON_ARRAY('create', 'read', 'update'), 'produk', JSON_ARRAY('read'))),
('merchant', 'Merchant', JSON_OBJECT('produk', JSON_ARRAY('create', 'read', 'update', 'delete'), 'pesanan', JSON_ARRAY('read')));

-- Insert contoh pengguna
INSERT INTO pengguna (username, email, kata_sandi, aktif) VALUES
('admin', 'admin@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE),
('john_doe', 'john@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE),
('jane_smith', 'jane@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', TRUE);

-- Assign peran
INSERT INTO pengguna_peran (pengguna_id, peran_id) VALUES
(1, 1), -- admin
(2, 2), -- pelanggan
(3, 2); -- pelanggan

-- Insert profil pengguna
INSERT INTO profil_pengguna (pengguna_id, nama_depan, nama_belakang, telepon, kota_id, kode_pos) VALUES
(1, 'Admin', 'User', '081234567890', 1, '10110'),
(2, 'John', 'Doe', '081234567891', 1, '10110'),
(3, 'Jane', 'Smith', '081234567892', 2, '12110');

-- Insert kategori produk
INSERT INTO kategori (nama, slug, deskripsi, aktif) VALUES
('Elektronik', 'elektronik', 'Produk elektronik', TRUE),
('Fashion', 'fashion', 'Produk fashion', TRUE),
('Makanan & Minuman', 'makanan-minuman', 'Produk makanan dan minuman', TRUE);

-- Insert subkategori
INSERT INTO kategori (nama, slug, induk_id, deskripsi, aktif) VALUES
('Laptop', 'laptop', 1, 'Laptop dan notebook', TRUE),
('Smartphone', 'smartphone', 1, 'Smartphone dan tablet', TRUE),
('Pakaian Pria', 'pakaian-pria', 2, 'Pakaian untuk pria', TRUE),
('Pakaian Wanita', 'pakaian-wanita', 2, 'Pakaian untuk wanita', TRUE);

-- Insert produk
INSERT INTO produk (nama, slug, deskripsi, harga, sku, kategori_id, aktif) VALUES
('Laptop ASUS ROG', 'laptop-asus-rog', 'Laptop gaming ASUS ROG dengan spesifikasi tinggi', 15000000, 'LAP-001', 4, TRUE),
('iPhone 15 Pro', 'iphone-15-pro', 'Smartphone Apple iPhone 15 Pro', 20000000, 'PHN-001', 5, TRUE),
('Samsung Galaxy S24', 'samsung-galaxy-s24', 'Smartphone Samsung Galaxy S24', 12000000, 'PHN-002', 5, TRUE),
('Kemeja Formal Pria', 'kemeja-formal-pria', 'Kemeja formal untuk pria', 250000, 'FAS-001', 6, TRUE),
('Dress Wanita', 'dress-wanita', 'Dress cantik untuk wanita', 350000, 'FAS-002', 7, TRUE);

-- Insert stok produk
INSERT INTO stok (produk_id, jumlah_stok, batas_pesan_ulang) VALUES
(1, 10, 2),
(2, 5, 1),
(3, 8, 2),
(4, 50, 10),
(5, 30, 5);

-- Insert metode pembayaran
INSERT INTO metode_pembayaran (nama, tipe, penyedia, aktif) VALUES
('Credit Card', 'kartu_kredit', 'Stripe', TRUE),
('Bank Transfer', 'transfer_bank', 'BCA', TRUE),
('E-Wallet', 'e_wallet', 'OVO', TRUE),
('Cash on Delivery', 'cod', NULL, TRUE);

-- Insert contoh pesanan
INSERT INTO pesanan (nomor_pesanan, pelanggan_id, total, subtotal, pajak, ongkir, status, alamat_pengiriman) VALUES
('ORD-20240101120000-2', 2, 20000000, 18181818, 1818182, 0, 'menunggu', 'Jl. Sudirman No. 123, Jakarta Pusat'),
('ORD-20240101130000-3', 3, 350000, 318182, 31818, 0, 'dibayar', 'Jl. Thamrin No. 456, Jakarta Selatan');

-- Insert item pesanan
INSERT INTO item_pesanan (pesanan_id, produk_id, jumlah, harga) VALUES
(1, 2, 1, 20000000), -- iPhone 15 Pro
(2, 5, 1, 350000);   -- Dress Wanita

-- Insert record pembayaran
INSERT INTO pembayaran (pesanan_id, metode_pembayaran_id, jumlah, status, id_transaksi) VALUES
(2, 1, 350000, 'selesai', 'TXN-20240101130000-3');

-- Insert gudang
INSERT INTO gudang (nama, kode, alamat, kota_id, kapasitas, aktif) VALUES
('Gudang Jakarta Pusat', 'WH-JKT-001', 'Jl. Gatot Subroto No. 100', 1, 10000, TRUE),
('Gudang Bandung', 'WH-BDG-001', 'Jl. Soekarno Hatta No. 200', 3, 8000, TRUE);

-- Insert pengiriman
INSERT INTO pengiriman (pesanan_id, gudang_id, nomor_resi, metode_pengiriman, kurir, status) VALUES
(2, 1, 'JNE1234567890', 'REG', 'JNE', 'dikirim');

-- Insert pelacakan pengiriman
INSERT INTO pelacakan (pengiriman_id, status, lokasi, catatan) VALUES
(1, 'dikirim', 'Jakarta Pusat', 'Paket telah dikirim dari gudang'),
(1, 'dalam_perjalanan', 'Jakarta Selatan', 'Paket sedang dalam perjalanan');

-- Insert ulasan produk
INSERT INTO ulasan (produk_id, pengguna_id, rating, judul, teks_ulasan, pembelian_terverifikasi, disetujui) VALUES
(2, 2, 5, 'Excellent Phone', 'Very satisfied with this phone. Great camera and performance!', TRUE, TRUE),
(5, 3, 4, 'Nice Dress', 'Good quality dress, fits perfectly!', TRUE, TRUE);

-- =====================================================
-- AKHIR SETUP DATABASE LENGKAP
-- =====================================================
-- 
-- Database sudah lengkap dengan:
-- ✅ 20+ Tabel dengan relasi lengkap (nama Bahasa Indonesia)
-- ✅ 45+ Indexes untuk optimasi
-- ✅ 1 Stored Procedure (proses_pembayaran_pesanan)
-- ✅ 2 Functions (hitung_total_pesanan, cek_ketersediaan_produk)
-- ✅ 5+ Triggers (audit logging, stock validation, order total update)
-- ✅ 3 Views (ringkasan_pesanan, katalog_produk, laporan_penjualan)
-- ✅ CRUD Functions untuk Pengguna, Produk, Transaksi
-- ✅ Seed Data untuk testing
--
-- Semua nama tabel dan kolom menggunakan Bahasa Indonesia
-- Penamaan lebih sederhana dan mudah dipahami
--
-- =====================================================

