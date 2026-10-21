-- 济南影院扩充：真实影院、影厅、座位及热度驱动的未来 14 天排片
-- MySQL 8.0；影院覆盖和场次数量由影片热度决定，并加入可复现的随机扰动。
USE DB;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS movie_heat (
  movie_id    BIGINT PRIMARY KEY,
  heat_score  INT NOT NULL COMMENT '综合热度，0-100',
  heat_label  VARCHAR(20) NOT NULL COMMENT '热度等级',
  update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_movie_heat_movie FOREIGN KEY (movie_id) REFERENCES movie(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影片排片热度';

INSERT INTO movie_heat (movie_id, heat_score, heat_label) VALUES
  (1, 90, '爆款'), (2, 86, '热门'), (3, 80, '热门'), (4, 75, '较热'),
  (5, 85, '热门'), (6, 68, '一般'), (7, 92, '爆款'), (8, 82, '热门'),
  (9, 72, '较热'), (10, 45, '冷门'), (11, 52, '冷门'), (12, 58, '一般'),
  (13, 96, '爆款')
ON DUPLICATE KEY UPDATE heat_score = VALUES(heat_score), heat_label = VALUES(heat_label);

-- 标记算法生成的场次，后续重算时只替换这部分，不影响人工排片和已有订单。
SET @source_col_exists = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'session' AND COLUMN_NAME = 'schedule_source'
);
SET @source_col_sql = IF(
  @source_col_exists = 0,
  'ALTER TABLE session ADD COLUMN schedule_source VARCHAR(30) DEFAULT NULL COMMENT ''排片来源'' AFTER status',
  'SELECT 1'
);
PREPARE source_col_stmt FROM @source_col_sql;
EXECUTE source_col_stmt;
DEALLOCATE PREPARE source_col_stmt;

START TRANSACTION;

INSERT INTO cinema (id, city, brand, district, name, address, phone) VALUES
  (1,  '济南', '万达影城',        '市中区', '万达影城（魏家庄店）',                    '经四路5号万达广场4层',                                      NULL),
  (2,  '济南', '万象影城',        '历下区', '万象影城（济南万象城IMAX激光店）',         '经十路11111号济南万象城5层516',                             NULL),
  (3,  '济南', 'BMC影城',         '历城区', 'BMC影城（中海湖畔U环宇金街店）',           '华山街道中海环宇金街商业19号楼208-212、214-226号商铺',       NULL),
  (4,  '济南', 'CGV影城',         '历城区', 'CGV影城（印象城IMAX店）',                  '花园路136-7号印象城6层',                                    NULL),
  (5,  '济南', 'CGV影城',         '历下区', 'CGV影城（龙湖杜比影院4DX店）',             '奥体西路3699号龙湖济南奥体天街A-5F-Z01号',                  NULL),
  (6,  '济南', 'SFC上影国际影城', '槐荫区', 'SFC上影国际影城（中建幸福MALL店）',        '青岛路与齐州路交叉口盛唐荟4楼',                             NULL),
  (7,  '济南', 'SFC上影国际影城', '槐荫区', 'SFC上影国际影城（复利广场店）',            '腊山街道魏华西路中段13号复利广场西塔四楼W419',              NULL),
  (8,  '济南', 'UME影城',         '槐荫区', 'UME影城（龙湖西城天街IMAX激光店）',        '兴福街道经十路北侧、腊山河东路西侧龙湖西城天街A栋5层',      NULL),
  (9,  '济南', 'UNI影城',         '历城区', 'UNI影城（中铁逸都银座店）',                '凤凰路6700号中铁逸都银座F4楼边厅',                          NULL),
  (10, '济南', 'V影荟影城',       '历城区', 'V影荟影城（凤鸣广场店）',                  '唐冶街道世纪大道10678号凤鸣广场A区L4-01号',                 NULL),
  (11, '济南', 'V影荟影城',       '莱芜区', 'V影荟影城（城发广场店）',                  '文化北路19号城发广场负2层',                                 NULL),
  (12, '济南', 'V影荟影城',       '长清区', 'V影荟影城（大学城银座店）',                '紫薇路与大学路交叉口银座购物广场3楼',                       NULL),
  (13, '济南', 'V影荟影城',       '历下区', 'V影荟影城（美莲广场店）',                  '新泺大街1166号美莲广场508',                                 NULL)
ON DUPLICATE KEY UPDATE
  city = VALUES(city), brand = VALUES(brand), district = VALUES(district),
  name = VALUES(name), address = VALUES(address), phone = VALUES(phone);

-- 每家影院至少三个影厅；容量与下面生成的座位矩阵保持一致。
INSERT INTO hall (id, cinema_id, name, hall_type, rows_no, cols_no, capacity) VALUES
  (5,  3,  '1号激光厅',       '激光',       8, 10, 80),
  (6,  3,  '2号巨幕厅',       '巨幕',      10, 12, 120),
  (7,  3,  '3号精品厅',       '普通',       9, 11, 99),
  (8,  4,  '1号IMAX厅',       'IMAX',      10, 12, 120),
  (9,  4,  '2号4DX厅',        '4DX',       10, 12, 120),
  (10, 4,  '3号激光厅',       '激光',       9, 11, 99),
  (11, 5,  '1号杜比影院',     'Dolby Cinema', 10, 12, 120),
  (12, 5,  '2号4DX厅',        '4DX',       10, 12, 120),
  (13, 5,  '3号激光厅',       '激光',       9, 11, 99),
  (14, 6,  '1号巨幕厅',       '巨幕',      10, 12, 120),
  (15, 6,  '2号激光厅',       '激光',       9, 11, 99),
  (16, 6,  '3号精品厅',       '普通',       8, 10, 80),
  (17, 7,  '1号巨幕厅',       '巨幕',      10, 12, 120),
  (18, 7,  '2号激光厅',       '激光',       9, 11, 99),
  (19, 7,  '3号精品厅',       '普通',       8, 10, 80),
  (20, 8,  '1号IMAX激光厅',   'IMAX',      10, 12, 120),
  (21, 8,  '2号杜比全景声厅', '杜比全景声', 10, 12, 120),
  (22, 8,  '3号激光厅',       '激光',       9, 11, 99),
  (23, 9,  '1号精品厅',       '普通',       8, 10, 80),
  (24, 9,  '2号儿童厅',       '儿童',       7,  9, 63),
  (25, 9,  '3号激光厅',       '激光',       9, 11, 99),
  (26, 10, '1号杜比全景声厅', '杜比全景声', 10, 12, 120),
  (27, 10, '2号儿童厅',       '儿童',       7,  9, 63),
  (28, 10, '3号激光厅',       '激光',       9, 11, 99),
  (29, 11, '1号巨幕厅',       '巨幕',      10, 12, 120),
  (30, 11, '2号激光厅',       '激光',       9, 11, 99),
  (31, 11, '3号精品厅',       '普通',       8, 10, 80),
  (32, 12, '1号杜比全景声厅', '杜比全景声', 10, 12, 120),
  (33, 12, '2号ALPD Pro厅',   'ALPD Pro',  10, 12, 120),
  (34, 12, '3号激光厅',       '激光',       9, 11, 99),
  (35, 13, '1号巨幕厅',       '巨幕',      10, 12, 120),
  (36, 13, '2号激光厅',       '激光',       9, 11, 99),
  (37, 13, '3号精品厅',       '普通',       8, 10, 80),
  (38, 1,  '3号激光厅',       '激光',       9, 11, 99),
  (39, 2,  '5号IMAX激光厅',   'IMAX',      10, 12, 120)
ON DUPLICATE KEY UPDATE
  cinema_id = VALUES(cinema_id), name = VALUES(name), hall_type = VALUES(hall_type),
  rows_no = VALUES(rows_no), cols_no = VALUES(cols_no), capacity = VALUES(capacity);

CREATE TEMPORARY TABLE IF NOT EXISTS tmp_expand_number (n INT PRIMARY KEY);
CREATE TEMPORARY TABLE IF NOT EXISTS tmp_expand_col_number (n INT PRIMARY KEY);
TRUNCATE TABLE tmp_expand_number;
TRUNCATE TABLE tmp_expand_col_number;
INSERT INTO tmp_expand_number (n) VALUES
  (0),(1),(2),(3),(4),(5),(6),(7),(8),(9),(10),(11),(12),(13);
INSERT INTO tmp_expand_col_number (n)
SELECT n FROM tmp_expand_number;

-- 第一排一号作为无障碍座，末排前两个作为情侣座，其余为普通座。
INSERT IGNORE INTO seat (hall_id, row_no, col_no, seat_type)
SELECT h.id,
       row_num.n + 1,
       col_num.n + 1,
       CASE
         WHEN row_num.n = 0 AND col_num.n = 0 THEN '无障碍'
         WHEN row_num.n = h.rows_no - 1 AND col_num.n IN (0, 1) THEN '情侣'
         ELSE '普通'
       END
FROM hall h
JOIN tmp_expand_number row_num ON row_num.n < h.rows_no
JOIN tmp_expand_col_number col_num ON col_num.n < h.cols_no
WHERE h.id BETWEEN 5 AND 39;

-- 重算时仅删除没有订单引用的算法场次；已售场次和人工排片保持不变。
DELETE gen
FROM session gen
LEFT JOIN orders o ON o.session_id = gen.id
WHERE gen.schedule_source = 'heat_based'
  AND gen.show_time >= CURDATE()
  AND o.id IS NULL;

DROP TEMPORARY TABLE IF EXISTS tmp_heat_selected;
DROP TEMPORARY TABLE IF EXISTS tmp_heat_candidates;

-- 热度决定每日覆盖影院数；CRC32 提供稳定随机顺序，同一日期重复执行结果一致。
CREATE TEMPORARY TABLE tmp_heat_selected AS
SELECT ranked.movie_id, ranked.heat_score, ranked.cinema_id, ranked.day_num
FROM (
  SELECT mh.movie_id,
         mh.heat_score,
         c.id AS cinema_id,
         day_num.n AS day_num,
         ROW_NUMBER() OVER (
           PARTITION BY mh.movie_id, day_num.n
           ORDER BY CRC32(CONCAT('cinema-', mh.movie_id, '-', day_num.n, '-', c.id))
         ) AS cinema_rank,
         GREATEST(
           3,
           LEAST(
             13,
             3 + FLOOR((mh.heat_score - 50) / 4)
             + MOD(CRC32(CONCAT('coverage-', mh.movie_id, '-', day_num.n)), 3) - 1
           )
         ) AS cinema_count
  FROM movie_heat mh
  JOIN movie m ON m.id = mh.movie_id AND m.status = 1
  JOIN cinema c ON c.city = '济南'
  JOIN tmp_expand_number day_num ON day_num.n BETWEEN 0 AND 13
) ranked
WHERE ranked.cinema_rank <= ranked.cinema_count;

-- 热度越高，每家入选影院分配的目标场次越多；低热影片通常只有 1-2 场。
CREATE TEMPORARY TABLE tmp_heat_candidates AS
SELECT selected.movie_id,
       selected.heat_score,
       selected.cinema_id,
       selected.day_num,
       repeat_num.n + 1 AS show_no
FROM tmp_heat_selected selected
JOIN tmp_expand_col_number repeat_num
  ON repeat_num.n < GREATEST(
    1,
    LEAST(
      4,
      1 + FLOOR(GREATEST(selected.heat_score - 45, 0) / 18)
      + MOD(CRC32(CONCAT('shows-', selected.movie_id, '-', selected.cinema_id, '-', selected.day_num)), 2)
    )
  );

-- 每家影院每天最多 15 场：先保证入选影片至少一场，再按热度分配加场。
INSERT INTO session (movie_id, hall_id, show_time, price, status, schedule_source)
SELECT planned.movie_id,
       h.id AS hall_id,
       DATE_ADD(
         DATE_ADD(CURDATE(), INTERVAL planned.day_num DAY),
         INTERVAL (9 * 60 + 30 + FLOOR((planned.session_pos - 1) / 3) * 180) MINUTE
       ) AS show_time,
       ROUND(
         m.base_price
         + FLOOR(planned.heat_score / 20)
         + CASE planned.cinema_id % 5 WHEN 0 THEN 8 WHEN 1 THEN 3 WHEN 2 THEN 6 WHEN 3 THEN 4 ELSE 7 END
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
       ) AS price,
       1,
       'heat_based'
FROM (
  SELECT candidate.*,
         ROW_NUMBER() OVER (
           PARTITION BY candidate.cinema_id, candidate.day_num
           ORDER BY candidate.show_no,
                    candidate.heat_score DESC,
                    CRC32(CONCAT('slot-', candidate.movie_id, '-', candidate.cinema_id, '-', candidate.day_num, '-', candidate.show_no))
         ) AS session_pos
  FROM tmp_heat_candidates candidate
) planned
JOIN movie m ON m.id = planned.movie_id
JOIN (
  SELECT id,
         cinema_id,
         hall_type,
         ROW_NUMBER() OVER (PARTITION BY cinema_id ORDER BY id) AS hall_pos
  FROM hall
  WHERE cinema_id BETWEEN 1 AND 13
) h ON h.cinema_id = planned.cinema_id
   AND h.hall_pos = MOD(planned.session_pos - 1, 3) + 1
WHERE planned.session_pos <= 15
  AND NOT EXISTS (
    SELECT 1
    FROM session existing
    WHERE existing.hall_id = h.id
      AND existing.show_time = DATE_ADD(
        DATE_ADD(CURDATE(), INTERVAL planned.day_num DAY),
        INTERVAL (9 * 60 + 30 + FLOOR((planned.session_pos - 1) / 3) * 180) MINUTE
      )
      AND existing.status = 1
  );

DROP TEMPORARY TABLE tmp_heat_candidates;
DROP TEMPORARY TABLE tmp_heat_selected;

DROP TEMPORARY TABLE tmp_expand_number;
DROP TEMPORARY TABLE tmp_expand_col_number;
COMMIT;
