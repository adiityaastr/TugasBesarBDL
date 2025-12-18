-- =====================================================
-- DATABASE E-COMMERCE - VERSI SEDERHANA
-- Platform E-Commerce - Versi MySQL
-- MySQL 8.0+
-- =====================================================
-- 
-- Versi sederhana namun lengkap untuk memenuhi requirement:
-- 1. User Management (Pengguna)
-- 2. Product Management (Produk)
-- 3. Transaction Management (Pesanan)
-- 4. Payment Management (Pembayaran)
-- 5. Audit Logging (Log Audit)
--
-- Fitur:
-- - Normalisasi 3NF
-- - Stored Procedures, Functions, Triggers, Views
-- - Audit Logging
-- - Indexes untuk optimasi
--
-- Cara penggunaan:
--   mysql -u root -p < complete_database_sederhana.sql
--
-- =====================================================

CREATE DATABASE IF NOT EXISTS ecommerce_enterprise;
USE ecommerce_enterprise;

-- =====================================================
-- 1. MODUL PENGGUNA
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
    diperbarui_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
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
    FOREIGN KEY (peran_id) REFERENCES peran(id) ON DELETE CASCADE
);

-- Index untuk modul pengguna
CREATE INDEX idx_pengguna_email ON pengguna(email);
CREATE INDEX idx_pengguna_username ON pengguna(username);

-- =====================================================
-- 2. MODUL PRODUK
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

-- Index untuk modul produk
CREATE INDEX idx_produk_kategori ON produk(kategori_id);
CREATE INDEX idx_produk_sku ON produk(sku);
CREATE INDEX idx_produk_aktif ON produk(aktif);

-- =====================================================
-- 3. MODUL TRANSAKSI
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
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE,
    FOREIGN KEY (produk_id) REFERENCES produk(id) ON DELETE RESTRICT,
    CONSTRAINT chk_jumlah_positif CHECK (jumlah > 0),
    CONSTRAINT chk_harga_positif CHECK (harga > 0)
);

-- Index untuk modul transaksi
CREATE INDEX idx_pesanan_pelanggan ON pesanan(pelanggan_id);
CREATE INDEX idx_pesanan_nomor ON pesanan(nomor_pesanan);
CREATE INDEX idx_pesanan_status ON pesanan(status);
CREATE INDEX idx_item_pesanan_id ON item_pesanan(pesanan_id);
CREATE INDEX idx_item_produk ON item_pesanan(produk_id);

-- =====================================================
-- 4. MODUL PEMBAYARAN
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

-- Index untuk modul pembayaran
CREATE INDEX idx_pembayaran_pesanan ON pembayaran(pesanan_id);
CREATE INDEX idx_pembayaran_status ON pembayaran(status);

-- =====================================================
-- 5. MODUL AUDIT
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

-- =====================================================
-- ADVANCED FEATURES
-- =====================================================

DELIMITER //

-- Function: Hitung Total Pesanan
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

-- Function: Cek Stok Produk
CREATE FUNCTION cek_stok_produk(p_produk_id INT, p_jumlah INT)
RETURNS BOOLEAN
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_stok INT;
    
    SELECT stok INTO v_stok
    FROM produk
    WHERE id = p_produk_id;
    
    IF v_stok IS NULL OR v_stok < p_jumlah THEN
        RETURN FALSE;
    END IF;
    
    RETURN TRUE;
END //

-- Stored Procedure: Buat Pesanan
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
        SET v_stok_cukup = cek_stok_produk(v_produk_id, v_jumlah);
        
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

-- Stored Procedure: Proses Pembayaran
CREATE PROCEDURE proses_pembayaran(
    IN p_pesanan_id INT,
    IN p_metode_pembayaran_id INT,
    IN p_id_transaksi VARCHAR(100),
    OUT p_status VARCHAR(20),
    OUT p_pesan TEXT
)
BEGIN
    DECLARE v_total_pesanan DECIMAL(10,2);
    DECLARE v_status_pesanan VARCHAR(20);
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'ERROR';
        SET p_pesan = CONCAT('Error: ', SQLERRM);
    END;
    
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
    
    -- Update status pesanan
    UPDATE pesanan
    SET status = 'dibayar'
    WHERE id = p_pesanan_id;
    
    SET p_status = 'SUCCESS';
    SET p_pesan = 'Pembayaran berhasil diproses';
    
    COMMIT;
    
    proc_label: BEGIN END;
END //

-- Trigger: Update Total Pesanan
CREATE TRIGGER update_total_pesanan_insert
AFTER INSERT ON item_pesanan
FOR EACH ROW
BEGIN
    UPDATE pesanan
    SET total = hitung_total_pesanan(NEW.pesanan_id),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = NEW.pesanan_id;
END //

CREATE TRIGGER update_total_pesanan_update
AFTER UPDATE ON item_pesanan
FOR EACH ROW
BEGIN
    UPDATE pesanan
    SET total = hitung_total_pesanan(NEW.pesanan_id),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = NEW.pesanan_id;
END //

CREATE TRIGGER update_total_pesanan_delete
AFTER DELETE ON item_pesanan
FOR EACH ROW
BEGIN
    UPDATE pesanan
    SET total = hitung_total_pesanan(OLD.pesanan_id),
        diperbarui_pada = CURRENT_TIMESTAMP
    WHERE id = OLD.pesanan_id;
END //

-- Trigger: Audit Log untuk Pengguna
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

CREATE TRIGGER audit_pengguna_update
AFTER UPDATE ON pengguna
FOR EACH ROW
BEGIN
    INSERT INTO log_audit (nama_tabel, id_record, aksi, nilai_lama, nilai_baru)
    VALUES ('pengguna', NEW.id, 'UPDATE', 
        JSON_OBJECT('id', OLD.id, 'username', OLD.username, 'email', OLD.email),
        JSON_OBJECT('id', NEW.id, 'username', NEW.username, 'email', NEW.email)
    );
END //

CREATE TRIGGER audit_pengguna_delete
AFTER DELETE ON pengguna
FOR EACH ROW
BEGIN
    INSERT INTO log_audit (nama_tabel, id_record, aksi, nilai_lama)
    VALUES ('pengguna', OLD.id, 'DELETE', 
        JSON_OBJECT('id', OLD.id, 'username', OLD.username, 'email', OLD.email)
    );
END //

DELIMITER ;

-- =====================================================
-- VIEWS
-- =====================================================

-- View: Ringkasan Pesanan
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

-- View: Katalog Produk
CREATE OR REPLACE VIEW katalog_produk AS
SELECT 
    pr.id,
    pr.nama,
    pr.deskripsi,
    pr.harga,
    pr.sku,
    pr.stok,
    k.nama AS kategori,
    pr.aktif,
    pr.dibuat_pada
FROM produk pr
LEFT JOIN kategori k ON pr.kategori_id = k.id;

-- =====================================================
-- SEED DATA
-- =====================================================

-- Insert peran
INSERT INTO peran (nama, deskripsi) VALUES
('admin', 'Administrator'),
('pelanggan', 'Pelanggan');

-- Insert pengguna
INSERT INTO pengguna (username, email, kata_sandi, nama_lengkap, telepon, aktif) VALUES
('admin', 'admin@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', 'Admin User', '081234567890', TRUE),
('john', 'john@example.com', '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5GyYqJqZqZqZq', 'John Doe', '081234567891', TRUE);

-- Assign peran
INSERT INTO pengguna_peran (pengguna_id, peran_id) VALUES
(1, 1), -- admin
(2, 2); -- pelanggan

-- Insert kategori
INSERT INTO kategori (nama, deskripsi) VALUES
('Elektronik', 'Produk elektronik'),
('Fashion', 'Produk fashion');

-- Insert produk
INSERT INTO produk (nama, deskripsi, harga, sku, kategori_id, stok) VALUES
('Laptop ASUS', 'Laptop gaming ASUS', 15000000, 'LAP-001', 1, 10),
('Smartphone iPhone', 'iPhone 15 Pro', 20000000, 'PHN-001', 1, 5),
('Kemeja Pria', 'Kemeja formal pria', 250000, 'FAS-001', 2, 50);

-- Insert metode pembayaran
INSERT INTO metode_pembayaran (nama) VALUES
('Credit Card'),
('Bank Transfer'),
('E-Wallet');

-- =====================================================
-- END OF DATABASE SETUP
-- =====================================================
-- 
-- Database sederhana dengan:
-- ✅ 10 Tabel (pengguna, peran, produk, kategori, pesanan, item_pesanan, pembayaran, metode_pembayaran, log_audit)
-- ✅ 2 Functions (hitung_total_pesanan, cek_stok_produk)
-- ✅ 2 Stored Procedures (buat_pesanan, proses_pembayaran)
-- ✅ 6 Triggers (update total, audit logging)
-- ✅ 2 Views (ringkasan_pesanan, katalog_produk)
-- ✅ Indexes untuk optimasi
-- ✅ Normalisasi 3NF
-- ✅ Audit Logging
--
-- =====================================================



