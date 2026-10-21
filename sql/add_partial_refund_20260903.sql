-- Partial refund: mark each order item as active or refunded. Run once on an existing database.
ALTER TABLE order_item
  ADD COLUMN status TINYINT NOT NULL DEFAULT 0;
ALTER TABLE order_item
  ADD INDEX idx_order_item_order_status (order_id, status);
