USE DB;
SET NAMES utf8mb4;

-- 补齐 2026-09-03 至 2026-09-20 的排片，并为 2026-08-26 至 2026-09-20
-- 生成按影片热度分层的统计演示订单。脚本可重复执行，不会重复创建场次或订单。

INSERT INTO `user` (username, password, real_name, role, balance, points, status)
SELECT 'stats_seed', 'DISABLED_STATS_ACCOUNT', '团体购票统计', 'user', 0, 0, 0
WHERE NOT EXISTS (SELECT 1 FROM `user` WHERE username = 'stats_seed');

SET @stats_user_id = (SELECT id FROM `user` WHERE username = 'stats_seed' LIMIT 1);

DROP TEMPORARY TABLE IF EXISTS tmp_seed_dates;
CREATE TEMPORARY TABLE tmp_seed_dates (show_date DATE PRIMARY KEY);
INSERT INTO tmp_seed_dates(show_date)
WITH RECURSIVE dates AS (
  SELECT DATE('2026-09-03') AS d
  UNION ALL SELECT DATE_ADD(d, INTERVAL 1 DAY) FROM dates WHERE d < '2026-09-20'
)
SELECT d FROM dates;

DROP TEMPORARY TABLE IF EXISTS tmp_seed_times;
CREATE TEMPORARY TABLE tmp_seed_times (show_clock TIME PRIMARY KEY);
INSERT INTO tmp_seed_times VALUES
('09:30:00'),('12:30:00'),('13:00:00'),('15:30:00'),('16:30:00'),
('18:30:00'),('20:00:00'),('21:30:00'),('23:30:00');

-- 每个影厅每天保留九个时段。影片采用稳定的热度加权排序：热度越高，被选中的
-- 影厅和时段越多；只有已到上映日且尚未下架的影片才进入候选集。
INSERT INTO session(movie_id, hall_id, show_time, price, status, schedule_source)
SELECT ranked.movie_id,
       ranked.hall_id,
       TIMESTAMP(ranked.show_date, ranked.show_clock),
       ROUND(ranked.base_price *
             CASE WHEN ranked.show_clock >= '18:00:00' THEN 1.12
                  WHEN ranked.show_clock < '12:00:00' THEN 0.92 ELSE 1 END, 2),
       1,
       'heat_seed_to_20260920'
FROM (
  SELECT d.show_date, t.show_clock, h.id AS hall_id, m.id AS movie_id, m.base_price,
         ROW_NUMBER() OVER (
           PARTITION BY d.show_date, t.show_clock, h.id
           ORDER BY CRC32(CONCAT('movie-', d.show_date, '-', t.show_clock, '-', h.id, '-', m.id))
                    / POW(GREATEST(COALESCE(mh.heat_score, 50), 10), 2.15)
         ) AS choice_rank
  FROM tmp_seed_dates d
  CROSS JOIN tmp_seed_times t
  CROSS JOIN hall h
  JOIN movie m ON m.release_date <= d.show_date AND m.offline_date >= d.show_date
  LEFT JOIN movie_heat mh ON mh.movie_id = m.id
) ranked
WHERE ranked.choice_rank = 1
  AND NOT EXISTS (
    SELECT 1 FROM session existing
    WHERE existing.hall_id = ranked.hall_id
      AND existing.show_time = TIMESTAMP(ranked.show_date, ranked.show_clock)
  );

-- 每场只创建一笔独立统计订单，不进入任何真实用户的钱包或个人订单。
INSERT INTO orders(
  order_no, user_id, session_id, original_price, discount_amount, total_price,
  payment_method, status, create_time, pay_time, order_source
)
SELECT CONCAT('S20', LPAD(s.id, 10, '0')),
       @stats_user_id, s.id, 0, 0, 0,
       IF(MOD(s.id, 2) = 0, 'WECHAT', 'ALIPAY'), 1,
       DATE_SUB(s.show_time, INTERVAL (2 + MOD(s.id, 5)) HOUR),
       DATE_SUB(s.show_time, INTERVAL (2 + MOD(s.id, 5)) HOUR),
       'sales_seed_to_20260920'
FROM session s
JOIN movie m ON m.id = s.movie_id
WHERE DATE(s.show_time) BETWEEN '2026-08-26' AND '2026-09-20'
  AND m.release_date <= DATE(s.show_time)
  AND m.offline_date >= DATE(s.show_time)
  AND NOT EXISTS (
    SELECT 1 FROM orders existing
    WHERE existing.order_source = 'sales_seed_to_20260920'
      AND existing.session_id = s.id
  );

DROP TEMPORARY TABLE IF EXISTS tmp_seed_sold;
CREATE TEMPORARY TABLE tmp_seed_sold ENGINE=InnoDB AS
SELECT o.session_id, oi.seat_id
FROM orders o
JOIN order_item oi ON oi.order_id = o.id
WHERE o.status IN (0, 1);
CREATE INDEX idx_tmp_seed_sold ON tmp_seed_sold(session_id, seat_id);

DROP TEMPORARY TABLE IF EXISTS tmp_seed_target;
CREATE TEMPORARY TABLE tmp_seed_target ENGINE=InnoDB AS
SELECT o.id AS order_id, s.id AS session_id, s.hall_id, s.price,
       GREATEST(0,
         LEAST(h.capacity,
           FLOOR(h.capacity * LEAST(0.92,
             (CASE
               WHEN COALESCE(mh.heat_score, 50) >= 90 THEN 0.72 + MOD(CRC32(CONCAT('occ-', s.id)), 17) / 100
               WHEN COALESCE(mh.heat_score, 50) >= 75 THEN 0.58 + MOD(CRC32(CONCAT('occ-', s.id)), 17) / 100
               WHEN COALESCE(mh.heat_score, 50) >= 60 THEN 0.42 + MOD(CRC32(CONCAT('occ-', s.id)), 17) / 100
               WHEN COALESCE(mh.heat_score, 50) >= 45 THEN 0.28 + MOD(CRC32(CONCAT('occ-', s.id)), 18) / 100
               ELSE 0.12 + MOD(CRC32(CONCAT('occ-', s.id)), 17) / 100
              END)
              + CASE WHEN TIME(s.show_time) >= '18:00:00' THEN 0.07
                     WHEN TIME(s.show_time) < '12:00:00' THEN -0.04 ELSE 0 END
              + CASE WHEN DAYOFWEEK(s.show_time) IN (1, 7) THEN 0.05 ELSE 0 END
           ))
         ) - COUNT(DISTINCT sold.seat_id)
       ) AS seats_needed
FROM orders o
JOIN session s ON s.id = o.session_id
JOIN hall h ON h.id = s.hall_id
LEFT JOIN movie_heat mh ON mh.movie_id = s.movie_id
LEFT JOIN tmp_seed_sold sold ON sold.session_id = s.id
WHERE o.order_source = 'sales_seed_to_20260920'
GROUP BY o.id, s.id, s.hall_id, s.price, h.capacity, mh.heat_score;
CREATE INDEX idx_tmp_seed_target ON tmp_seed_target(order_id, hall_id);

DROP TEMPORARY TABLE IF EXISTS tmp_seed_candidates;
CREATE TEMPORARY TABLE tmp_seed_candidates ENGINE=InnoDB AS
SELECT target.order_id, st.id AS seat_id, target.price, target.seats_needed,
       ROW_NUMBER() OVER (
         PARTITION BY target.order_id
         ORDER BY CRC32(CONCAT('seat-', target.order_id, '-', st.id))
       ) AS seat_rank
FROM tmp_seed_target target
JOIN seat st ON st.hall_id = target.hall_id
LEFT JOIN tmp_seed_sold sold
       ON sold.session_id = target.session_id AND sold.seat_id = st.id
WHERE sold.seat_id IS NULL
  AND target.seats_needed > 0;

INSERT INTO order_item(order_id, seat_id, price)
SELECT order_id, seat_id, price
FROM tmp_seed_candidates
WHERE seat_rank <= seats_needed;

UPDATE orders o
JOIN (
  SELECT oi.order_id, SUM(oi.price) AS amount
  FROM order_item oi
  JOIN orders seeded ON seeded.id = oi.order_id
  WHERE seeded.order_source = 'sales_seed_to_20260920'
  GROUP BY oi.order_id
) total ON total.order_id = o.id
SET o.original_price = total.amount,
    o.total_price = total.amount
WHERE o.order_source = 'sales_seed_to_20260920';

DELETE o FROM orders o
WHERE o.order_source = 'sales_seed_to_20260920'
  AND NOT EXISTS (SELECT 1 FROM order_item oi WHERE oi.order_id = o.id);

DROP TEMPORARY TABLE IF EXISTS tmp_seed_candidates;
DROP TEMPORARY TABLE IF EXISTS tmp_seed_target;
DROP TEMPORARY TABLE IF EXISTS tmp_seed_sold;
DROP TEMPORARY TABLE IF EXISTS tmp_seed_times;
DROP TEMPORARY TABLE IF EXISTS tmp_seed_dates;

