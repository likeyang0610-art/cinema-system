USE DB;
SET NAMES utf8mb4;

-- 独立的统计演示账号，禁止登录，不影响真实用户钱包和个人订单。
INSERT INTO `user` (username, password, real_name, role, balance, points, status)
SELECT 'stats_seed', 'DISABLED_STATS_ACCOUNT', '团体购票统计', 'user', 0, 0, 0
WHERE NOT EXISTS (SELECT 1 FROM `user` WHERE username = 'stats_seed');

SET @stats_user_id = (SELECT id FROM `user` WHERE username = 'stats_seed' LIMIT 1);

-- 为从今天开始 8 天内的可售场次增加一笔团体购票订单。
-- 目标上座率由影片热度和场次稳定随机值共同决定。
-- 爆款 68%–83%，热门 53%–70%，较热 38%–55%，一般 23%–40%，冷门 8%–25%。
INSERT INTO orders (
  order_no, user_id, session_id, original_price, discount_amount, total_price,
  payment_method, status, create_time, pay_time, order_source
)
SELECT CONCAT('SG', DATE_FORMAT(CURDATE(), '%Y%m%d'), LPAD(s.id, 6, '0')),
       @stats_user_id,
       s.id,
       0, 0, 0,
       IF(MOD(s.id, 2) = 0, 'WECHAT', 'ALIPAY'),
       1,
       LEAST(DATE_SUB(s.show_time, INTERVAL (1 + MOD(s.id, 4)) DAY), DATE_SUB(NOW(), INTERVAL MOD(s.id, 36) HOUR)),
       LEAST(DATE_SUB(s.show_time, INTERVAL (1 + MOD(s.id, 4)) DAY), DATE_SUB(NOW(), INTERVAL MOD(s.id, 36) HOUR)),
       'occupancy_boost_20260825'
FROM session s
WHERE s.status = 1
  AND DATE(s.show_time) BETWEEN CURDATE() AND DATE_ADD(CURDATE(), INTERVAL 7 DAY)
  AND NOT EXISTS (
    SELECT 1 FROM orders existing
    WHERE existing.order_source = 'occupancy_boost_20260825' AND existing.session_id = s.id
  );

-- 重复执行脚本时，只重建独立统计账号的模拟座位，真实用户订单不受影响。
DELETE oi
FROM order_item oi
JOIN orders seeded ON seeded.id = oi.order_id
WHERE seeded.order_source = 'occupancy_boost_20260825';

DROP TEMPORARY TABLE IF EXISTS tmp_occupancy_sold_seat;
CREATE TEMPORARY TABLE tmp_occupancy_sold_seat (
  session_id BIGINT NOT NULL,
  seat_id BIGINT NOT NULL,
  PRIMARY KEY (session_id, seat_id)
) ENGINE=InnoDB
AS
SELECT DISTINCT sold_order.session_id, sold_item.seat_id
FROM orders sold_order
JOIN order_item sold_item ON sold_item.order_id = sold_order.id
WHERE sold_order.status IN (0, 1);

DROP TEMPORARY TABLE IF EXISTS tmp_occupancy_candidate;
CREATE TEMPORARY TABLE tmp_occupancy_candidate ENGINE=InnoDB AS
SELECT o.id AS order_id,
       st.id AS seat_id,
       s.price,
       ROW_NUMBER() OVER (
         PARTITION BY o.id ORDER BY CRC32(CONCAT('seat-', o.id, '-', st.id))
       ) AS seat_rank,
       FLOOR(h.capacity * (
         CASE
           WHEN COALESCE(mh.heat_score, 50) >= 90
             THEN 0.68 + MOD(CRC32(CONCAT('occ-', s.id)), 16) / 100
           WHEN COALESCE(mh.heat_score, 50) >= 75
             THEN 0.53 + MOD(CRC32(CONCAT('occ-', s.id)), 18) / 100
           WHEN COALESCE(mh.heat_score, 50) >= 60
             THEN 0.38 + MOD(CRC32(CONCAT('occ-', s.id)), 18) / 100
           WHEN COALESCE(mh.heat_score, 50) >= 45
             THEN 0.23 + MOD(CRC32(CONCAT('occ-', s.id)), 18) / 100
           ELSE 0.08 + MOD(CRC32(CONCAT('occ-', s.id)), 18) / 100
         END
       )) AS target_seats
FROM orders o
JOIN session s ON s.id = o.session_id
JOIN hall h ON h.id = s.hall_id
JOIN seat st ON st.hall_id = h.id
LEFT JOIN movie_heat mh ON mh.movie_id = s.movie_id
LEFT JOIN tmp_occupancy_sold_seat sold
       ON sold.session_id = s.id AND sold.seat_id = st.id
WHERE o.order_source = 'occupancy_boost_20260825'
  AND sold.seat_id IS NULL
  AND NOT EXISTS (SELECT 1 FROM order_item own_item WHERE own_item.order_id = o.id);

INSERT INTO order_item (order_id, seat_id, price)
SELECT order_id, seat_id, price
FROM tmp_occupancy_candidate
WHERE seat_rank <= target_seats;

UPDATE orders o
JOIN (
  SELECT oi.order_id, SUM(oi.price) AS total_price
  FROM order_item oi
  JOIN orders seeded ON seeded.id = oi.order_id
  WHERE seeded.order_source = 'occupancy_boost_20260825'
  GROUP BY oi.order_id
) amount ON amount.order_id = o.id
SET o.original_price = amount.total_price,
    o.total_price = amount.total_price
WHERE o.order_source = 'occupancy_boost_20260825';

DELETE o FROM orders o
WHERE o.order_source = 'occupancy_boost_20260825'
  AND NOT EXISTS (SELECT 1 FROM order_item oi WHERE oi.order_id = o.id);

DROP TEMPORARY TABLE IF EXISTS tmp_occupancy_candidate;
DROP TEMPORARY TABLE IF EXISTS tmp_occupancy_sold_seat;
