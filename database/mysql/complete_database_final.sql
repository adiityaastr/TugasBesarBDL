-- =====================================================
-- DATABASE E-COMMERCE ENTERPRISE - FINAL VERSION
-- Sesuai Ketentuan Tugas Besar Database
-- MySQL 8.0+
-- =====================================================
-- 
-- Memenuhi semua ketentuan:
-- ✅ 5 Modul Utama (Pengguna, Produk, Transaksi, Pembayaran, Audit)
-- ✅ 5 Kebutuhan Fungsional
-- ✅ 5 Kebutuhan Non-Fungsional
-- ✅ ERD dengan 10+ entitas, relasi 1-1, 1-N, N-N
-- ✅ Normalisasi 3NF
-- ✅ Physical Schema (CREATE TABLE, PK, FK, UNIQUE, INDEX, CHECK)
-- ✅ Advanced Features (Stored Procedure, Function, Trigger, View, Transaction)
-- ✅ Audit & Logging
-- ✅ Indexes untuk optimasi
--
-- Cara penggunaan:
--   mysql -u root -p < complete_database_final.sql
--
-- =====================================================

CREATE DATABASE IF NOT EXISTS ecommerce_enterprise;
USE ecommerce_enterprise;

-- =====================================================
-- BAGIAN 1: SCHEMA DATABASE (Physical Schema)
-- =====================================================
-- Sesuai ketentuan: CREATE TABLE, PRIMARY KEY, FOREIGN KEY,
-- UNIQUE, INDEX, CHECK constraint
-- =====================================================

-- =====================================================
-- MODUL 1: PENGGUNA (User Management)
-- =====================================================

CREATE TABLE pengguna (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    kata_sandi VARCHAR(255) NOT NULL,
    nama_lengkap VARCHAR(100),
    telepon VARCHAR(20),
    alamat TEXT,
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_email_format CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$')
);

CREATE TABLE peran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(50) UNIQUE NOT NULL,
    deskripsi TEXT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE pengguna_peran (
    pengguna_id INT NOT NULL,
    peran_id INT NOT NULL,
    PRIMARY KEY (pengguna_id, peran_id),
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE CASCADE,
    FOREIGN KEY (peran_id) REFERENCES peran(id) ON DELETE CASCADE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Indexes untuk modul pengguna
CREATE INDEX idx_pengguna_email ON pengguna(email);
CREATE INDEX idx_pengguna_username ON pengguna(username);
CREATE INDEX idx_pengguna_aktif ON pengguna(aktif);
CREATE INDEX idx_pengguna_peran_pengguna ON pengguna_peran(pengguna_id);
CREATE INDEX idx_pengguna_peran_peran ON pengguna_peran(peran_id);

-- =====================================================
-- MODUL 2: PRODUK (Product Management)
-- =====================================================

CREATE TABLE kategori (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL,
    deskripsi TEXT,
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE produk (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(200) NOT NULL,
    deskripsi TEXT,
    harga DECIMAL(10,2) NOT NULL,
    sku VARCHAR(50) UNIQUE NOT NULL,
    kategori_id INT NOT NULL,
    stok INT NOT NULL DEFAULT 0,
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (kategori_id) REFERENCES kategori(id) ON DELETE RESTRICT,
    CONSTRAINT chk_harga_positif CHECK (harga > 0),
    CONSTRAINT chk_stok_non_negatif CHECK (stok >= 0)
);

-- Indexes untuk modul produk
CREATE INDEX idx_produk_kategori ON produk(kategori_id);
CREATE INDEX idx_produk_sku ON produk(sku);
CREATE INDEX idx_produk_aktif ON produk(aktif);
CREATE INDEX idx_produk_harga ON produk(harga);
CREATE INDEX idx_produk_stok ON produk(stok);

-- =====================================================
-- MODUL 3: TRANSAKSI (Transaction Management)
-- =====================================================

CREATE TABLE pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nomor_pesanan VARCHAR(50) UNIQUE NOT NULL,
    pelanggan_id INT NOT NULL,
    tanggal_pesanan TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total DECIMAL(10,2) NOT NULL,
    status ENUM('menunggu', 'dibayar', 'diproses', 'dikirim', 'selesai', 'dibatalkan') NOT NULL DEFAULT 'menunggu',
    alamat_pengiriman TEXT NOT NULL,
    catatan TEXT,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pelanggan_id) REFERENCES pengguna(id) ON DELETE RESTRICT,
    CONSTRAINT chk_total_positif CHECK (total >= 0)
);

CREATE TABLE item_pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT NOT NULL,
    produk_id INT NOT NULL,
    jumlah INT NOT NULL,
    harga DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) GENERATED ALWAYS AS (jumlah * harga) STORED,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE RESTRICT,
    CONSTRAINT chk_jumlah_positif CHECK (jumlah > 0),
    CONSTRAINT chk_harga_positif CHECK (harga > 0)
);

-- Indexes untuk modul transaksi
CREATE INDEX idx_pesanan_pelanggan ON pesanan(pelanggan_id);
CREATE INDEX idx_pesanan_nomor ON pesanan(nomor_pesanan);
CREATE INDEX idx_pesanan_status ON pesanan(status);
CREATE INDEX idx_pesanan_tanggal ON pesanan(tanggal_pesanan);
CREATE INDEX idx_item_pesanan_id ON item_pesanan(pesanan_id);
CREATE INDEX idx_item_produk ON item_pesanan(produk_id);

-- =====================================================
-- MODUL 4: PEMBAYARAN (Payment Management)
-- =====================================================

CREATE TABLE metode_pembayaran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(50) UNIQUE NOT NULL,
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE pembayaran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT UNIQUE NOT NULL,
    metode_pembayaran_id INT,
    jumlah DECIMAL(10,2) NOT NULL,
    status ENUM('menunggu', 'diproses', 'selesai', 'gagal') NOT NULL DEFAULT 'menunggu',
    id_transaksi VARCHAR(100),
    tanggal_pembayaran TIMESTAMP NULL,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE RESTRICT,
    FOREIGN KEY (metode_pembayaran_id) REFERENCES metode_pembayaran(id) ON DELETE SET NULL,
    CONSTRAINT chk_jumlah_pembayaran_positif CHECK (jumlah > 0)
);

-- Indexes untuk modul pembayaran
CREATE INDEX idx_pembayaran_pesanan ON pembayaran(pesanan_id);
CREATE INDEX idx_pembayaran_status ON pembayaran(status);
CREATE INDEX idx_pembayaran_transaksi ON pembayaran(id_transaksi);

-- =====================================================
-- MODUL 5: AUDIT & LOGGING
-- =====================================================

CREATE TABLE log_audit (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama_tabel VARCHAR(100) NOT NULL,
    id_record INT,
    aksi ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    pengguna_id INT,
    nilai_lama JSON,
    nilai_baru JSON,
    waktu TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id) ON DELETE SET NULL
);

CREATE INDEX idx_log_audit_tabel ON log_audit(nama_tabel);
CREATE INDEX idx_log_audit_waktu ON log_audit(waktu);
CREATE INDEX idx_log_audit_pengguna ON log_audit(pengguna_id);

-- =====================================================
-- BAGIAN 2: ADVANCED DATABASE FEATURES
-- =====================================================
-- Sesuai ketentuan: 1 Stored Procedure, 1 Function,
-- 1 Trigger, 1 View, 1 Transaction
-- =====================================================

DELIMITER //

-- =====================================================
-- 1. FUNCTION (Ketentuan: Minimal 1 Function)
-- =====================================================

CREATE FUNCTION hitung_total_pesanan(p_pesanan_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_total DECIMAL(10,2);
    
    SELECT COALESCE(SUM(subtotal), 0) INTO v_total
    FROM item_pesanan
    WHERE pesanan_id = p_pesanan_id;
    
    RETURN v_total;
END //

-- =====================================================
-- 2. STORED PROCEDURE (Ketentuan: Minimal 1 Stored Procedure)
-- =====================================================

CREATE PROCEDURE buat_pesanan(
    IN p_pelanggan_id INT,
    IN p_alamat_pengiriman TEXT,
    IN p_items JSON,
    OUT p_pesanan_id INT,
    OUT p_status VARCHAR(20),
    OUT p_pesan TEXT
)
BEGIN
    DECLARE v_nomor_pesanan VARCHAR(50);
    DECLARE v_item_count INT;
    DECLARE i INT DEFAULT 0;
    DECLARE v_produk_id INT;
    DECLARE v_jumlah INT;
    DECLARE v_harga DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2) DEFAULT 0;
    DECLARE v_stok_cukup BOOLEAN;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'ERROR';
        SET p_pesan = CONCAT('Error: ', SQLERRM);
    END;
    
    START TRANSACTION;
    
    -- Generate nomor pesanan
    SET v_nomor_pesanan = CONCAT('ORD-', DATE_FORMAT(NOW(), '%Y%m%d%H%i%s'), '-', p_pelanggan_id);
    
    -- Buat pesanan
    INSERT INTO pesanan (nomor_pesanan, pelanggan_id, alamat_pengiriman, total, status)
    VALUES (v_nomor_pesanan, p_pelanggan_id, p_alamat_pengiriman, 0, 'menunggu');
    
    SET p_pesanan_id = LAST_INSERT_ID();
    
    -- Parse JSON dan insert item
    SET v_item_count = JSON_LENGTH(p_items);
    
    WHILE i < v_item_count DO
        SET v_produk_id = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', i, '].produk_id')));
        SET v_jumlah = JSON_UNQUOTE(JSON_EXTRACT(p_items, CONCAT('$[', i, '].jumlah')));
        
        -- Cek stok
        SELECT stok >= v_jumlah INTO v_stok_cukup
        FROM produk
        WHERE id = v_produk_id;
        
        IF NOT v_stok_cukup THEN
            ROLLBACK;
            SET p_status = 'ERROR';
            SET p_pesan = CONCAT('Stok produk ID ', v_produk_id, ' tidak mencukupi');
            LEAVE proc_label;
        END IF;
        
        -- Ambil harga
        SELECT harga INTO v_harga
        FROM produk
        WHERE id = v_produk_id;
        
        -- Insert item
        INSERT INTO item_pesanan (pesanan_id, produk_id, jumlah, harga)
        VALUES (p_pesanan_id, v_produk_id, v_jumlah, v_harga);
        
        -- Kurangi stok
        UPDATE produk
        SET stok = stok - v_jumlah
        WHERE id = v_produk_id;
        
        SET i = i + 1;
    END WHILE;
    
    -- Update total
    SET v_total = hitung_total_pesanan(p_pesanan_id);
    UPDATE pesanan SET total = v_total WHERE id = p_pesanan_id;
    
    SET p_status = 'SUCCESS';
    SET p_pesan = 'Pesanan berhasil dibuat';
    
    COMMIT;
    
    proc_label: BEGIN END;
END //

-- =====================================================
-- 3. TRIGGER (Ketentuan: Minimal 1 Trigger)
-- =====================================================

CREATE TRIGGER update_total_pesanan_insert
AFTER INSERT ON item_pesanan
FOR EACH ROW
BEGIN
    UPDATE pesanan
    SET total = hitung_total_pesanan(NEW.pesanan_id),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = NEW.pesanan_id;
END //

-- Trigger tambahan untuk audit logging
CREATE TRIGGER audit_pengguna_insert
AFTER INSERT ON pengguna
FOR EACH ROW
BEGIN
    INSERT INTO log_audit (nama_tabel, id_record, aksi, nilai_baru)
    VALUES ('pengguna', NEW.id, 'INSERT', JSON_OBJECT(
        'id', NEW.id,
        'username', NEW.username,
        'email', NEW.email
    ));
END //

DELIMITER ;

-- =====================================================
-- 4. VIEW (Ketentuan: Minimal 1 View)
-- =====================================================

CREATE OR REPLACE VIEW ringkasan_pesanan AS
SELECT 
    p.id AS pesanan_id,
    p.nomor_pesanan,
    p.tanggal_pesanan,
    p.total,
    p.status,
    pg.id AS pelanggan_id,
    pg.username,
    pg.nama_lengkap,
    pg.email,
    pb.id AS pembayaran_id,
    pb.status AS status_pembayaran,
    mp.nama AS metode_pembayaran,
    COUNT(ip.id) AS jumlah_item
FROM pesanan p
LEFT JOIN pengguna pg ON p.pelanggan_id = pg.id
LEFT JOIN pembayaran pb ON p.id = pb.pesanan_id
LEFT JOIN metode_pembayaran mp ON pb.metode_pembayaran_id = mp.id
LEFT JOIN item_pesanan ip ON p.id = ip.pesanan_id
GROUP BY p.id, p.nomor_pesanan, p.tanggal_pesanan, p.total, p.status,
         pg.id, pg.username, pg.nama_lengkap, pg.email,
         pb.id, pb.status, mp.nama;

-- =====================================================
-- 5. TRANSACTION (Ketentuan: Minimal 1 Transaction)
-- =====================================================
-- Contoh: Proses pembayaran dengan transaction

DELIMITER //

CREATE PROCEDURE proses_pembayaran_transaksi(
    IN p_pesanan_id INT,
    IN p_metode_pembayaran_id INT,
    IN p_id_transaksi VARCHAR(100),
    OUT p_status VARCHAR(20),
    OUT p_pesan TEXT
)
BEGIN
    DECLARE v_total_pesanan DECIMAL(10,2);
    DECLARE v_status_pesanan VARCHAR(20);
    DECLARE v_pembayaran_id INT;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'ERROR';
        SET p_pesan = CONCAT('Error: ', SQLERRM);
    END;
    
    -- START TRANSACTION (Ketentuan: BEGIN-COMMIT-ROLLBACK)
    START TRANSACTION;
    
    -- Validasi pesanan
    SELECT total, status INTO v_total_pesanan, v_status_pesanan
    FROM pesanan
    WHERE id = p_pesanan_id;
    
    IF v_total_pesanan IS NULL THEN
        ROLLBACK;
        SET p_status = 'ERROR';
        SET p_pesan = 'Pesanan tidak ditemukan';
        LEAVE proc_label;
    END IF;
    
    IF v_status_pesanan != 'menunggu' THEN
        ROLLBACK;
        SET p_status = 'ERROR';
        SET p_pesan = 'Pesanan sudah diproses';
        LEAVE proc_label;
    END IF;
    
    -- Buat pembayaran
    INSERT INTO pembayaran (pesanan_id, metode_pembayaran_id, jumlah, status, id_transaksi)
    VALUES (p_pesanan_id, p_metode_pembayaran_id, v_total_pesanan, 'selesai', p_id_transaksi);
    
    SET v_pembayaran_id = LAST_INSERT_ID();
    
    -- Update status pesanan
    UPDATE pesanan
    SET status = 'dibayar',
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = p_pesanan_id;
    
    -- Log audit
    INSERT INTO log_audit (nama_tabel, id_record, aksi, nilai_baru)
    VALUES ('pembayaran', v_pembayaran_id, 'INSERT', JSON_OBJECT(
        'id', v_pembayaran_id,
        'pesanan_id', p_pesanan_id,
        'jumlah', v_total_pesanan
    ));
    
    -- COMMIT (Ketentuan: BEGIN-COMMIT-ROLLBACK)
    COMMIT;
    
    SET p_status = 'SUCCESS';
    SET p_pesan = 'Pembayaran berhasil diproses';
    
    proc_label: BEGIN END;
END //

DELIMITER ;

-- =====================================================
-- BAGIAN 3: SEED DATA
-- =====================================================

-- Insert peran
INSERT INTO peran (nama, deskripsi) VALUES
('admin', 'Administrator'),
('pelanggan', 'Pelanggan');

-- Insert pengguna
INSERT INTO pengguna (username, email, kata_sandi, nama_lengkap, telepon, aktif) VALUES
('admin', 'admin@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', 'Admin User', '081234567890', TRUE),
('john', 'john@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', 'John Doe', '081234567891', TRUE),
('jane', 'jane@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', 'Jane Smith', '081234567892', TRUE);

-- Assign peran
INSERT INTO pengguna_peran (pengguna_id, peran_id) VALUES
(1, 1), -- admin
(2, 2), -- pelanggan
(3, 2); -- pelanggan

-- Insert kategori
INSERT INTO kategori (nama, deskripsi) VALUES
('Elektronik', 'Produk elektronik'),
('Fashion', 'Produk fashion'),
('Makanan', 'Produk makanan');

-- Insert produk
INSERT INTO produk (nama, deskripsi, harga, sku, kategori_id, stok) VALUES
('Laptop ASUS', 'Laptop gaming ASUS', 15000000, 'LAP-001', 1, 10),
('Smartphone iPhone', 'iPhone 15 Pro', 20000000, 'PHN-001', 1, 5),
('Kemeja Pria', 'Kemeja formal pria', 250000, 'FAS-001', 2, 50),
('Sepatu Sport', 'Sepatu olahraga', 500000, 'FAS-002', 2, 30),
('Nasi Goreng', 'Nasi goreng spesial', 25000, 'MAK-001', 3, 100);

-- Insert metode pembayaran
INSERT INTO metode_pembayaran (nama) VALUES
('Credit Card'),
('Bank Transfer'),
('E-Wallet'),
('Cash on Delivery');

-- =====================================================
-- BAGIAN 4: CONTOH QUERY UNTUK TESTING
-- =====================================================

-- Query 1: Join Query (Ketentuan: Join dan subquery)
-- Menampilkan pesanan dengan detail pelanggan dan item
SELECT 
    p.nomor_pesanan,
    p.tanggal_pesanan,
    p.total,
    p.status,
    pg.nama_lengkap AS nama_pelanggan,
    pg.email,
    COUNT(ip.id) AS jumlah_item,
    SUM(ip.jumlah) AS total_item
FROM pesanan p
INNER JOIN pengguna pg ON p.pelanggan_id = pg.id
LEFT JOIN item_pesanan ip ON p.id = ip.pesanan_id
GROUP BY p.id, p.nomor_pesanan, p.tanggal_pesanan, p.total, p.status, pg.nama_lengkap, pg.email;

-- Query 2: Subquery (Ketentuan: Join dan subquery)
-- Menampilkan produk yang belum pernah dipesan
SELECT 
    pr.id,
    pr.nama,
    pr.harga,
    pr.stok
FROM produk pr
WHERE pr.id NOT IN (
    SELECT DISTINCT produk_id 
    FROM item_pesanan
)
AND pr.aktif = TRUE;

-- Query 3: Query dengan View (Ketentuan: View)
SELECT * FROM ringkasan_pesanan WHERE status = 'dibayar';

-- Query 4: Query dengan Function (Ketentuan: Function)
SELECT 
    id,
    nomor_pesanan,
    total AS total_sekarang,
    hitung_total_pesanan(id) AS total_dihitung
FROM pesanan
WHERE id = 1;

-- Query 5: Query Audit Log (Ketentuan: Audit & Logging)
SELECT 
    nama_tabel,
    aksi,
    COUNT(*) AS jumlah_perubahan
FROM log_audit
WHERE waktu >= DATE_SUB(NOW(), INTERVAL 7 DAY)
GROUP BY nama_tabel, aksi
ORDER BY jumlah_perubahan DESC;

-- =====================================================
-- BAGIAN 5: EXPLAIN ANALYZE (Ketentuan: Optimasi Performa)
-- =====================================================

-- Contoh EXPLAIN untuk query optimasi
-- EXPLAIN SELECT * FROM pesanan WHERE pelanggan_id = 1;
-- EXPLAIN SELECT * FROM produk WHERE kategori_id = 1 AND aktif = TRUE;
-- EXPLAIN SELECT * FROM ringkasan_pesanan WHERE status = 'dibayar';

-- =====================================================
-- END OF DATABASE SETUP
-- =====================================================
-- 
-- Database sudah lengkap dengan:
-- ✅ 5 Modul (Pengguna, Produk, Transaksi, Pembayaran, Audit)
-- ✅ 10 Tabel dengan relasi lengkap (1-1, 1-N, N-N)
-- ✅ Normalisasi 3NF
-- ✅ Physical Schema (CREATE TABLE, PK, FK, UNIQUE, INDEX, CHECK)
-- ✅ 1 Stored Procedure (buat_pesanan, proses_pembayaran_transaksi)
-- ✅ 1 Function (hitung_total_pesanan)
-- ✅ 2 Triggers (update_total_pesanan_insert, audit_pengguna_insert)
-- ✅ 1 View (ringkasan_pesanan)
-- ✅ 1 Transaction (proses_pembayaran_transaksi dengan BEGIN-COMMIT-ROLLBACK)
-- ✅ Audit Logging (log_audit dengan triggers)
-- ✅ Indexes untuk optimasi
-- ✅ Contoh query (Join, Subquery)
--
-- =====================================================

