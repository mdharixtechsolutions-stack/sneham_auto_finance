-- Voucher uniqueness check and migration for MySQL 8 / MariaDB.
-- BACK UP FIRST: mysqldump -u <user> -p <database> vouchers > vouchers_before_004.sql
-- Run against the configured application database. It adds book_type if missing,
-- runs read-only checks, then validates duplicates again before changing indexes.

-- Older XAMPP schemas may not have book_type. Adding it with the existing
-- accounted default is non-destructive and lets the checks use the app scope.
DROP PROCEDURE IF EXISTS ensure_voucher_book_type;
DELIMITER //
CREATE PROCEDURE ensure_voucher_book_type()
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'vouchers'
      AND COLUMN_NAME = 'book_type'
  ) THEN
    ALTER TABLE vouchers
      ADD COLUMN book_type VARCHAR(16) NOT NULL DEFAULT 'accounted' AFTER branch_id;
  END IF;
END//
DELIMITER ;
CALL ensure_voucher_book_type();
DROP PROCEDURE ensure_voucher_book_type;

SELECT branch_id, book_type, voucher_no, COUNT(*) AS duplicate_count,
       GROUP_CONCAT(id ORDER BY id SEPARATOR ', ') AS voucher_ids
FROM vouchers
WHERE voucher_no IS NOT NULL AND TRIM(voucher_no) <> ''
GROUP BY branch_id, book_type, voucher_no
HAVING COUNT(*) > 1;

SELECT id, branch_id, book_type, voucher_no
FROM vouchers
WHERE voucher_no IS NULL OR TRIM(voucher_no) = ''
ORDER BY branch_id, book_type, id;

SELECT INDEX_NAME, NON_UNIQUE,
       GROUP_CONCAT(COLUMN_NAME ORDER BY SEQ_IN_INDEX SEPARATOR ', ') AS indexed_columns
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'vouchers'
GROUP BY INDEX_NAME, NON_UNIQUE
ORDER BY INDEX_NAME;

-- MIGRATION: run only after the duplicate query above returns no rows.
-- NULL voucher numbers are allowed multiple times by MySQL unique indexes.
UPDATE vouchers SET voucher_no = NULL WHERE TRIM(COALESCE(voucher_no, '')) = '';

DROP PROCEDURE IF EXISTS migrate_voucher_scope_index;
DELIMITER //
CREATE PROCEDURE migrate_voucher_scope_index()
BEGIN
  IF EXISTS (
    SELECT 1 FROM (
      SELECT branch_id, book_type, voucher_no
      FROM vouchers
      WHERE branch_id IS NOT NULL AND voucher_no IS NOT NULL AND TRIM(voucher_no) <> ''
      GROUP BY branch_id, book_type, voucher_no
      HAVING COUNT(*) > 1
    ) AS duplicate_vouchers
  ) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Duplicate branch/book/voucher_no rows exist; resolve them before changing voucher indexes.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'vouchers'
      AND INDEX_NAME = 'uq_vouchers_number'
  ) THEN
    ALTER TABLE vouchers DROP INDEX uq_vouchers_number;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM INFORMATION_SCHEMA.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'vouchers'
      AND INDEX_NAME = 'uq_vouchers_scope_number'
  ) THEN
    ALTER TABLE vouchers
      ADD UNIQUE KEY uq_vouchers_scope_number (branch_id, book_type, voucher_no);
  END IF;

END//
DELIMITER ;

CALL migrate_voucher_scope_index();
DROP PROCEDURE migrate_voucher_scope_index;

-- Confirm the final index definition.
SELECT INDEX_NAME, NON_UNIQUE,
       GROUP_CONCAT(COLUMN_NAME ORDER BY SEQ_IN_INDEX SEPARATOR ', ') AS indexed_columns
FROM INFORMATION_SCHEMA.STATISTICS
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'vouchers'
GROUP BY INDEX_NAME, NON_UNIQUE
ORDER BY INDEX_NAME;
