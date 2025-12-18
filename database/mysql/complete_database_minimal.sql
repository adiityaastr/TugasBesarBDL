-- =====================================================
-- DATABASE E-COMMERCE - VERSI MINIMAL
-- Tetap memenuhi semua ketentuan tugas besar,
-- tetapi dibuat sesederhana dan sependek mungkin.
-- 
-- Modul:
-- 1. Pengguna
-- 2. Produk
-- 3. Transaksi
-- 4. Pembayaran
-- 5. Audit
-- =====================================================

CREATE DATABASE IF NOT EXISTS ecommerce_enterprise_minimal;
USE ecommerce_enterprise_minimal;

-- =====================================================
-- 1. MODUL PENGGUNA
-- =====================================================

CREATE TABLE pengguna (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    kata_sandi VARCHAR(255) NOT NULL,
    nama_lengkap VARCHAR(100),
    aktif BOOLEAN DEFAULT TRUE,
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE peran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE pengguna_peran (
    pengguna_id INT NOT NULL,
    peran_id INT NOT NULL,
    PRIMARY KEY (pengguna_id, peran_id),
    FOREIGN KEY (pengguna_id) REFERENCES pengguna(id),
    FOREIGN KEY (peran_id) REFERENCES peran(id)
);

CREATE INDEX idx_pengguna_email ON pengguna(email);

-- =====================================================
-- 2. MODUL PRODUK
-- =====================================================

CREATE TABLE kategori (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(100) NOT NULL
);

CREATE TABLE produk (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(200) NOT NULL,
    harga DECIMAL(10,2) NOT NULL,
    sku VARCHAR(50) UNIQUE NOT NULL,
    kategori_id INT NOT NULL,
    stok INT NOT NULL DEFAULT 0,
    aktif BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (kategori_id) REFERENCES kategori(id)
);

CREATE INDEX idx_produk_kategori ON produk(kategori_id);

-- =====================================================
-- 3. MODUL TRANSAKSI
-- =====================================================

CREATE TABLE pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nomor_pesanan VARCHAR(50) UNIQUE NOT NULL,
    pelanggan_id INT NOT NULL,
    tanggal_pesanan TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total DECIMAL(10,2) NOT NULL DEFAULT 0,
    status ENUM('menunggu', 'dibayar', 'selesai') NOT NULL DEFAULT 'menunggu',
    FOREIGN KEY (pelanggan_id) REFERENCES pengguna(id)
);

CREATE TABLE item_pesanan (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT NOT NULL,
    produk_id INT NOT NULL,
    jumlah INT NOT NULL,
    harga DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id),
    FOREIGN KEY (produk_id) REFERENCES produk(id)
);

CREATE INDEX idx_pesanan_pelanggan ON pesanan(pelanggan_id);
CREATE INDEX idx_item_pesanan_pesanan ON item_pesanan(pesanan_id);

-- =====================================================
-- 4. MODUL PEMBAYARAN
-- =====================================================

CREATE TABLE metode_pembayaran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama VARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE pembayaran (
    id INT AUTO_INCREMENT PRIMARY KEY,
    pesanan_id INT UNIQUE NOT NULL,
    metode_pembayaran_id INT,
    jumlah DECIMAL(10,2) NOT NULL,
    status ENUM('menunggu', 'selesai') NOT NULL DEFAULT 'menunggu',
    FOREIGN KEY (pesanan_id) REFERENCES pesanan(id),
    FOREIGN KEY (metode_pembayaran_id) REFERENCES metode_pembayaran(id)
);

CREATE INDEX idx_pembayaran_status ON pembayaran(status);

-- =====================================================
-- 5. MODUL AUDIT
-- =====================================================

CREATE TABLE log_audit (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nama_tabel VARCHAR(100) NOT NULL,
    id_record INT,
    aksi ENUM('INSERT','UPDATE','DELETE') NOT NULL,
    waktu TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_log_audit_tabel ON log_audit(nama_tabel);

-- Tabel tambahan untuk mencatat hasil benchmark index vs non-index
CREATE TABLE log_benchmark (
    id INT AUTO_INCREMENT PRIMARY KEY,
    jenis VARCHAR(50) NOT NULL,      -- 'index_email' atau 'noindex_nama'
    iterasi INT NOT NULL,
    waktu_ms INT NOT NULL,           -- waktu eksekusi dalam milidetik (perkiraan)
    dibuat_pada TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- =====================================================
-- ADVANCED FEATURES (VERSI MINIMAL)
-- =====================================================

-- 1 FUNCTION: hitung_total_pesanan
DELIMITER //
CREATE FUNCTION hitung_total_pesanan(p_pesanan_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10,2);
    SELECT COALESCE(SUM(jumlah * harga),0) INTO v_total
    FROM item_pesanan
    WHERE pesanan_id = p_pesanan_id;
    RETURN v_total;
END //

-- 1 STORED PROCEDURE (+ TRANSACTION): sp_buat_pesanan_sederhana
-- Asumsi: 1 pesanan hanya untuk 1 produk (paling sederhana)
CREATE PROCEDURE sp_buat_pesanan_sederhana(
    IN p_pelanggan_id INT,
    IN p_produk_id INT,
    IN p_jumlah INT,
    IN p_metode_pembayaran_id INT,
    OUT p_pesanan_id INT,
    OUT p_status VARCHAR(20)
)
BEGIN
    DECLARE v_harga DECIMAL(10,2);
    DECLARE v_total DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'ROLLBACK';
    END;

    START TRANSACTION;

    SELECT harga INTO v_harga FROM produk WHERE id = p_produk_id;
    SET v_total = v_harga * p_jumlah;

    INSERT INTO pesanan (nomor_pesanan, pelanggan_id, total)
    VALUES (CONCAT('ORD-', UNIX_TIMESTAMP()), p_pelanggan_id, v_total);
    SET p_pesanan_id = LAST_INSERT_ID();

    INSERT INTO item_pesanan (pesanan_id, produk_id, jumlah, harga)
    VALUES (p_pesanan_id, p_produk_id, p_jumlah, v_harga);

    INSERT INTO pembayaran (pesanan_id, metode_pembayaran_id, jumlah, status)
    VALUES (p_pesanan_id, p_metode_pembayaran_id, v_total, 'selesai');

    UPDATE pesanan SET status = 'dibayar' WHERE id = p_pesanan_id;

    COMMIT;
    SET p_status = 'SUKSES';
END //

-- 1 TRIGGER: log insert pengguna ke log_audit
CREATE TRIGGER trg_log_pengguna_insert
AFTER INSERT ON pengguna
FOR EACH ROW
BEGIN
    INSERT INTO log_audit (nama_tabel, id_record, aksi)
    VALUES ('pengguna', NEW.id, 'INSERT');
END //
DELIMITER ;

-- 1 VIEW: ringkasan_pesanan_sederhana
CREATE OR REPLACE VIEW v_ringkasan_pesanan AS
SELECT 
    p.id AS pesanan_id,
    p.nomor_pesanan,
    p.tanggal_pesanan,
    p.total,
    p.status,
    g.username AS pelanggan,
    pb.status AS status_pembayaran
FROM pesanan p
JOIN pengguna g ON p.pelanggan_id = g.id
LEFT JOIN pembayaran pb ON p.id = pb.pesanan_id;

-- =====================================================
-- PROCEDURE BENCHMARK: BANDINKAN INDEX vs NON-INDEX
-- =====================================================
-- Menjalankan query berkali-kali dan mencatat waktu eksekusi (ms)
-- ke tabel log_benchmark.
-- - jenis = 'index_email'  -> WHERE email = 'userX@example.com' (ADA index)
-- - jenis = 'noindex_nama' -> WHERE nama_lengkap = 'User X' (TANPA index)

DELIMITER //
CREATE PROCEDURE sp_benchmark_index_vs_noindex(
    IN p_iterasi INT
)
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE v_start DATETIME(6);
    DECLARE v_end DATETIME(6);
    DECLARE v_ms INT;
    DECLARE v_rand INT;
    DECLARE v_dummy INT;

    -- Bersihkan log sebelumnya (opsional)
    DELETE FROM log_benchmark;

    -- Benchmark query DENGAN index (email)
    SET i = 1;
    WHILE i <= p_iterasi DO
        SET v_rand = FLOOR(1 + RAND() * 400);  -- asumsi data dummy >= 400 user

        SET v_start = NOW(6);
        SELECT id INTO v_dummy
        FROM pengguna
        WHERE email = CONCAT('user', v_rand, '@example.com');
        SET v_end = NOW(6);

        SET v_ms = TIMESTAMPDIFF(MICROSECOND, v_start, v_end) / 1000;

        INSERT INTO log_benchmark (jenis, iterasi, waktu_ms)
        VALUES ('index_email', i, v_ms);

        SET i = i + 1;
    END WHILE;

    -- Benchmark query TANPA index (nama_lengkap)
    SET i = 1;
    WHILE i <= p_iterasi DO
        SET v_rand = FLOOR(1 + RAND() * 400);

        SET v_start = NOW(6);
        SELECT id INTO v_dummy
        FROM pengguna
        WHERE nama_lengkap = CONCAT('User ', v_rand);
        SET v_end = NOW(6);

        SET v_ms = TIMESTAMPDIFF(MICROSECOND, v_start, v_end) / 1000;

        INSERT INTO log_benchmark (jenis, iterasi, waktu_ms)
        VALUES ('noindex_nama', i, v_ms);

        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- =====================================================
-- PROCEDURE: GENERATE DATA DUMMY UNTUK UJI INDEX (500 ROW FIXED)
-- =====================================================
-- Tujuan:
-- - Menghasilkan banyak data secara otomatis
-- - Digunakan untuk membandingkan query yang menggunakan index dan yang tidak
--   Contoh:
--     EXPLAIN SELECT * FROM pengguna WHERE email = 'user400@example.com';   -- pakai index
--     EXPLAIN SELECT * FROM pengguna WHERE nama_lengkap = 'User 400';       -- tanpa index

DELIMITER //

CREATE PROCEDURE sp_generate_dummy_data()
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE v_offset INT DEFAULT 0;

    -- Cari nomor terakhir user yang sudah ada, pola: 'user<number>'
    SELECT COALESCE(
        MAX(CAST(SUBSTRING(username, 5) AS UNSIGNED)),
        0
    ) INTO v_offset
    FROM pengguna
    WHERE username LIKE 'user%';

    -- Buat 500 data dummy pengguna, dimulai dari user(v_offset+1)
    WHILE i <= 500 DO
        INSERT INTO pengguna (username, email, kata_sandi, nama_lengkap, aktif)
        VALUES (
            CONCAT('user', v_offset + i),
            CONCAT('user', v_offset + i, '@example.com'),
            'hash_dummy',
            CONCAT('User ', v_offset + i),
            TRUE
        );
        SET i = i + 1;
    END WHILE;

    -- Reset counter untuk pesanan (juga 500 data)
    SET i = 1;

    -- Buat data dummy pesanan untuk pengguna id = 2 (user1) agar distribusi sederhana
    WHILE i <= 500 DO
        INSERT INTO pesanan (nomor_pesanan, pelanggan_id, total)
        VALUES (
            CONCAT('ORD-DM-', i),
            2,
            100000
        );
        SET i = i + 1;
    END WHILE;
END //

DELIMITER ;

-- =====================================================
-- SEED DATA SINGKAT
-- =====================================================

INSERT INTO peran (nama) VALUES ('admin'), ('pelanggan');

INSERT INTO pengguna (username, email, kata_sandi, nama_lengkap, aktif) VALUES
('admin', 'admin@example.com', 'hash_admin', 'Admin', TRUE),
('user1', 'user1@example.com', 'hash_user1', 'User Satu', TRUE);

INSERT INTO pengguna_peran (pengguna_id, peran_id) VALUES (1,1),(2,2);

INSERT INTO kategori (nama) VALUES ('Elektronik');

INSERT INTO produk (nama, harga, sku, kategori_id, stok) VALUES
('Laptop', 10000000, 'SKU-001', 1, 5);

INSERT INTO metode_pembayaran (nama) VALUES ('Transfer Bank');

-- Contoh pemanggilan procedure (untuk dokumentasi):
-- CALL sp_buat_pesanan_sederhana(2, 1, 1, 1, @pesanan_id, @status);
-- SELECT @pesanan_id, @status;

-- Contoh pemanggilan procedure data dummy:
-- CALL sp_generate_dummy_data();
-- EXPLAIN SELECT * FROM pengguna WHERE email = 'user400@example.com';
-- EXPLAIN SELECT * FROM pengguna WHERE nama_lengkap = 'User 400';

-- Contoh query untuk optimasi & analisis performa:
-- EXPLAIN SELECT * FROM pesanan WHERE pelanggan_id = 1;
-- EXPLAIN SELECT * FROM v_ringkasan_pesanan WHERE status = 'dibayar';

-- =====================================================
-- END - VERSI MINIMAL
-- =====================================================
