USE DB;
SET NAMES utf8mb4;

-- 将统计演示订单号调整为与普通订单接近的 16 位长度。
UPDATE orders
SET order_no = CONCAT('SG', DATE_FORMAT(create_time, '%Y%m%d'), LPAD(id, 6, '0'))
WHERE order_source = 'occupancy_boost_20260825';
