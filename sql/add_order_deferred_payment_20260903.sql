-- Run once on an existing database.
ALTER TABLE orders
  ADD COLUMN expire_time DATETIME DEFAULT NULL AFTER create_time;
ALTER TABLE orders
  ADD INDEX idx_orders_pending_expire (status, expire_time);

-- Backfill pending orders from their creation time.
UPDATE orders
SET expire_time = DATE_ADD(create_time, INTERVAL 15 MINUTE)
WHERE status = 0 AND expire_time IS NULL AND create_time IS NOT NULL;
