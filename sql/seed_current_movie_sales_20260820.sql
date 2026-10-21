-- 为 2026-08-20 猫眼济南热映快照补齐基础排片、订单、票数、已售座位和票房。
-- 数据与影片热度相关，并用来源字段隔离，可重复执行。

USE DB;
SET NAMES utf8mb4;

-- 增加可追踪的演示订单来源，不依赖人工改表。
SET @order_source_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'orders' AND COLUMN_NAME = 'order_source'
);
SET @order_source_sql = IF(
  @order_source_exists = 0,
  'ALTER TABLE orders ADD COLUMN order_source VARCHAR(40) DEFAULT NULL COMMENT ''订单来源'' AFTER pay_time',
  'SELECT 1'
);
PREPARE order_source_stmt FROM @order_source_sql;
EXECUTE order_source_stmt;
DEALLOCATE PREPARE order_source_stmt;

SET @order_source_index_exists = (
  SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'orders' AND INDEX_NAME = 'idx_order_source'
);
SET @order_source_index_sql = IF(
  @order_source_index_exists = 0,
  'ALTER TABLE orders ADD INDEX idx_order_source (order_source)',
  'SELECT 1'
);
PREPARE order_source_index_stmt FROM @order_source_index_sql;
EXECUTE order_source_index_stmt;
DEALLOCATE PREPARE order_source_index_stmt;

DROP PROCEDURE IF EXISTS sp_seed_maoyan_extra_sessions;
DELIMITER $$
CREATE PROCEDURE sp_seed_maoyan_extra_sessions()
BEGIN
  DECLARE finished INT DEFAULT 0;
  DECLARE current_movie_id BIGINT;
  DECLARE current_missing INT;
  DECLARE movie_cursor CURSOR FOR
    SELECT movie_id, missing_count
    FROM tmp_schedule_need
    WHERE missing_count > 0
    ORDER BY heat_score ASC, movie_id;
  DECLARE CONTINUE HANDLER FOR NOT FOUND SET finished = 1;

  OPEN movie_cursor;
  movie_loop: LOOP
    FETCH movie_cursor INTO current_movie_id, current_missing;
    IF finished = 1 THEN
      LEAVE movie_loop;
    END IF;

    INSERT INTO session (movie_id, hall_id, show_time, price, status, schedule_source)
    SELECT current_movie_id,
           h.id,
           DATE_ADD(DATE_ADD(CURDATE(), INTERVAL day_no.n DAY), INTERVAL 23 HOUR) + INTERVAL 30 MINUTE,
           ROUND(
             m.base_price + FLOOR(mh.heat_score / 20)
             + CASE
                 WHEN h.hall_type = '4DX' THEN 16
                 WHEN h.hall_type IN ('IMAX', 'Dolby Cinema') THEN 15
                 WHEN h.hall_type IN ('杜比全景声', 'ALPD Pro') THEN 12
                 WHEN h.hall_type IN ('巨幕', '激光') THEN 8
                 WHEN h.hall_type = '儿童' THEN 3
                 WHEN h.hall_type = '3D' THEN 5
                 ELSE 0
               END,
             2
           ),
           1,
           'maoyan_extra_20260820'
    FROM tmp_movie_cinema allowed
    JOIN hall h ON h.cinema_id = allowed.cinema_id
    JOIN tmp_seed_number day_no ON day_no.n < 14
    JOIN movie m ON m.id = current_movie_id
    JOIN movie_heat mh ON mh.movie_id = current_movie_id
    WHERE allowed.movie_id = current_movie_id
      AND NOT EXISTS (
        SELECT 1 FROM session occupied
        WHERE occupied.hall_id = h.id
          AND occupied.show_time = DATE_ADD(DATE_ADD(CURDATE(), INTERVAL day_no.n DAY), INTERVAL 23 HOUR) + INTERVAL 30 MINUTE
      )
    ORDER BY day_no.n,
             CRC32(CONCAT('extra-slot-', current_movie_id, '-', h.id, '-', day_no.n)),
             h.id
    LIMIT current_missing;
  END LOOP;
  CLOSE movie_cursor;
END$$
DELIMITER ;

START TRANSACTION;

-- 只重建本脚本的演示销售数据，真实订单不受影响。
DELETE oi
FROM order_item oi
JOIN orders o ON o.id = oi.order_id
WHERE o.order_source = 'maoyan_sales_20260820';

DELETE FROM orders WHERE order_source = 'maoyan_sales_20260820';

-- 重建尚未被真实订单引用的补充排片。
DELETE s
FROM session s
LEFT JOIN orders o ON o.session_id = s.id
WHERE s.schedule_source = 'maoyan_extra_20260820' AND o.id IS NULL;

DROP TEMPORARY TABLE IF EXISTS tmp_seed_digit_ones;
DROP TEMPORARY TABLE IF EXISTS tmp_seed_digit_tens;
DROP TEMPORARY TABLE IF EXISTS tmp_seed_digit_hundreds;
DROP TEMPORARY TABLE IF EXISTS tmp_seed_number;
DROP TEMPORARY TABLE IF EXISTS tmp_schedule_need;
DROP TEMPORARY TABLE IF EXISTS tmp_movie_cinema;
DROP TEMPORARY TABLE IF EXISTS tmp_movie_session_ranked;
DROP TEMPORARY TABLE IF EXISTS tmp_order_seed;
DROP TEMPORARY TABLE IF EXISTS tmp_available_seat;
DROP TEMPORARY TABLE IF EXISTS tmp_ticket_number;

CREATE TEMPORARY TABLE tmp_seed_digit_ones (n INT PRIMARY KEY);
CREATE TEMPORARY TABLE tmp_seed_digit_tens (n INT PRIMARY KEY);
CREATE TEMPORARY TABLE tmp_seed_digit_hundreds (n INT PRIMARY KEY);
INSERT INTO tmp_seed_digit_ones (n) VALUES (0),(1),(2),(3),(4),(5),(6),(7),(8),(9);
INSERT INTO tmp_seed_digit_tens SELECT n FROM tmp_seed_digit_ones;
INSERT INTO tmp_seed_digit_hundreds SELECT n FROM tmp_seed_digit_ones;

CREATE TEMPORARY TABLE tmp_seed_number (n INT PRIMARY KEY);
INSERT INTO tmp_seed_number (n)
SELECT ones.n + tens.n * 10 + hundreds.n * 100
FROM tmp_seed_digit_ones ones
JOIN tmp_seed_digit_tens tens
JOIN tmp_seed_digit_hundreds hundreds;

-- 保证冷门片也有可选排片，热度越高基础场次越多。
CREATE TEMPORARY TABLE tmp_schedule_need AS
SELECT mh.movie_id,
       mh.heat_score,
       GREATEST(
         CASE
           WHEN mh.heat_score >= 90 THEN 160
           WHEN mh.heat_score >= 80 THEN 120
           WHEN mh.heat_score >= 70 THEN 90
           WHEN mh.heat_score >= 60 THEN 65
           WHEN mh.heat_score >= 50 THEN 45
           ELSE 28
         END - COUNT(CASE WHEN s.status = 1 AND s.show_time > NOW() THEN 1 END),
         0
       ) AS missing_count
FROM movie_heat mh
JOIN movie m ON m.id = mh.movie_id AND m.status = 1
LEFT JOIN session s ON s.movie_id = mh.movie_id
GROUP BY mh.movie_id, mh.heat_score;

-- 补排仅使用影片原先按热度分配到的影院，不扩大冷门片的影院覆盖。
CREATE TEMPORARY TABLE tmp_movie_cinema AS
SELECT DISTINCT s.movie_id, h.cinema_id
FROM session s
JOIN hall h ON h.id = s.hall_id
JOIN movie m ON m.id = s.movie_id AND m.status = 1
WHERE s.schedule_source = 'maoyan_20260820';

-- 使用 23:30 夜场增补排片，不占用原有日间场次。
CALL sp_seed_maoyan_extra_sessions();

-- 为未来两周场次生成预售订单；单片订单量由热度决定。
CREATE TEMPORARY TABLE tmp_movie_session_ranked AS
SELECT ranked.*
FROM (
  SELECT s.id AS session_id,
         s.movie_id,
         s.hall_id,
         s.price,
         ROW_NUMBER() OVER (PARTITION BY s.movie_id ORDER BY s.show_time, s.id) AS session_pos,
         COUNT(*) OVER (PARTITION BY s.movie_id) AS session_count
  FROM session s
  JOIN movie m ON m.id = s.movie_id AND m.status = 1
  WHERE s.status = 1
    AND s.show_time > NOW()
    AND s.show_time < DATE_ADD(CURDATE(), INTERVAL 15 DAY)
) ranked;

CREATE TEMPORARY TABLE tmp_order_seed AS
SELECT CONCAT('MYN260820-M', LPAD(base.movie_id, 2, '0'), '-', LPAD(base.order_seq, 3, '0')) AS order_no,
       base.movie_id,
       base.order_seq,
       base.session_id,
       base.hall_id,
       base.price,
       base.order_slot,
       base.ticket_count,
       base.order_status,
       base.create_time,
       CASE
         WHEN base.order_status IN (1, 3)
         THEN DATE_ADD(base.create_time, INTERVAL (3 + MOD(CRC32(CONCAT('pay-', base.movie_id, '-', base.order_seq)), 28)) MINUTE)
         ELSE NULL
       END AS pay_time
FROM (
  SELECT mh.movie_id,
         order_no.n + 1 AS order_seq,
         selected.session_id,
         selected.hall_id,
         selected.price,
         FLOOR(order_no.n / selected.session_count) AS order_slot,
         1 + MOD(CRC32(CONCAT('tickets-', mh.movie_id, '-', order_no.n + 1)), 3) AS ticket_count,
         CASE
           WHEN MOD(CRC32(CONCAT('status-', mh.movie_id, '-', order_no.n + 1)), 100) < 82 THEN 1
           WHEN MOD(CRC32(CONCAT('status-', mh.movie_id, '-', order_no.n + 1)), 100) < 90 THEN 0
           WHEN MOD(CRC32(CONCAT('status-', mh.movie_id, '-', order_no.n + 1)), 100) < 96 THEN 2
           ELSE 3
         END AS order_status,
         DATE_SUB(
           NOW(),
           INTERVAL (30 + MOD(CRC32(CONCAT('created-', mh.movie_id, '-', order_no.n + 1)), 10020)) MINUTE
         ) AS create_time
  FROM movie_heat mh
  JOIN movie m ON m.id = mh.movie_id AND m.status = 1
  JOIN tmp_seed_number order_no
    ON order_no.n < LEAST(140, 40 + ROUND((mh.heat_score - 35) * 1.5))
  JOIN tmp_movie_session_ranked selected
    ON selected.movie_id = mh.movie_id
   AND selected.session_pos = MOD(order_no.n, selected.session_count) + 1
) base;

-- 先记录每个场次当前仍可使用的座位，以避让真实用户已购座位。
CREATE TEMPORARY TABLE tmp_available_seat AS
SELECT selected_sessions.session_id,
       seat.id AS seat_id,
       ROW_NUMBER() OVER (PARTITION BY selected_sessions.session_id ORDER BY seat.id) AS seat_pos
FROM (SELECT DISTINCT session_id, hall_id FROM tmp_order_seed) selected_sessions
JOIN seat ON seat.hall_id = selected_sessions.hall_id
WHERE NOT EXISTS (
  SELECT 1
  FROM order_item existing_item
  JOIN orders existing_order ON existing_order.id = existing_item.order_id
  WHERE existing_order.session_id = selected_sessions.session_id
    AND existing_order.status IN (0, 1)
    AND existing_item.seat_id = seat.id
);

INSERT INTO orders
  (order_no, user_id, session_id, total_price, status, create_time, pay_time, order_source)
SELECT seed.order_no,
       MOD(seed.movie_id + seed.order_seq * 7, 15) + 1,
       seed.session_id,
       seed.price * seed.ticket_count,
       seed.order_status,
       seed.create_time,
       seed.pay_time,
       'maoyan_sales_20260820'
FROM tmp_order_seed seed;

CREATE TEMPORARY TABLE tmp_ticket_number (n INT PRIMARY KEY);
INSERT INTO tmp_ticket_number (n) VALUES (1),(2),(3);

INSERT INTO order_item (order_id, seat_id, price)
SELECT o.id,
       available.seat_id,
       seed.price
FROM tmp_order_seed seed
JOIN orders o
  ON o.order_no = seed.order_no AND o.order_source = 'maoyan_sales_20260820'
JOIN tmp_ticket_number ticket ON ticket.n <= seed.ticket_count
JOIN tmp_available_seat available
  ON available.session_id = seed.session_id
 AND available.seat_pos = seed.order_slot * 3 + ticket.n;

-- 若个别影厅座位数不足，以实际生成的票数回写订单金额。
UPDATE orders o
JOIN (
  SELECT oi.order_id, SUM(oi.price) AS actual_total
  FROM order_item oi
  JOIN orders seeded_order ON seeded_order.id = oi.order_id
  WHERE seeded_order.order_source = 'maoyan_sales_20260820'
  GROUP BY oi.order_id
) totals ON totals.order_id = o.id
SET o.total_price = totals.actual_total
WHERE o.order_source = 'maoyan_sales_20260820';

DROP TEMPORARY TABLE tmp_ticket_number;
DROP TEMPORARY TABLE tmp_available_seat;
DROP TEMPORARY TABLE tmp_order_seed;
DROP TEMPORARY TABLE tmp_movie_session_ranked;
DROP TEMPORARY TABLE tmp_movie_cinema;
DROP TEMPORARY TABLE tmp_schedule_need;
DROP TEMPORARY TABLE tmp_seed_number;
DROP TEMPORARY TABLE tmp_seed_digit_hundreds;
DROP TEMPORARY TABLE tmp_seed_digit_tens;
DROP TEMPORARY TABLE tmp_seed_digit_ones;

COMMIT;

DROP PROCEDURE IF EXISTS sp_seed_maoyan_extra_sessions;

SELECT m.id,
       m.title,
       mh.heat_score,
       COUNT(DISTINCT CASE WHEN s.status = 1 AND s.show_time > NOW() THEN s.id END) AS future_sessions,
       COUNT(DISTINCT o.id) AS seeded_orders,
       COUNT(DISTINCT oi.id) AS seeded_tickets,
       ROUND(COALESCE(SUM(CASE WHEN o.status = 1 THEN oi.price ELSE 0 END), 0), 2) AS paid_box_office
FROM movie m
JOIN movie_heat mh ON mh.movie_id = m.id
LEFT JOIN session s ON s.movie_id = m.id
LEFT JOIN orders o
  ON o.session_id = s.id AND o.order_source = 'maoyan_sales_20260820'
LEFT JOIN order_item oi ON oi.order_id = o.id
WHERE m.status = 1
GROUP BY m.id, m.title, mh.heat_score
ORDER BY mh.heat_score DESC, m.id;
