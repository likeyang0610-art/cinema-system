-- 将影片热度扩展为“影片 + 日期”维度，并生成 2026-08-11 至 2026-09-22 的演示热度。
-- 不新增表，保留 movie_heat 作为热度数据来源。
USE DB;
SET NAMES utf8mb4;

START TRANSACTION;

ALTER TABLE movie_heat ADD COLUMN heat_date DATE NULL AFTER movie_id;
UPDATE movie_heat SET heat_date = DATE(update_time) WHERE heat_date IS NULL;
ALTER TABLE movie_heat MODIFY heat_date DATE NOT NULL;
ALTER TABLE movie_heat DROP PRIMARY KEY,
  ADD PRIMARY KEY (movie_id, heat_date),
  ADD INDEX idx_movie_heat_date (heat_date, movie_id);

COMMIT;

DROP TEMPORARY TABLE IF EXISTS tmp_heat_baseline;
CREATE TEMPORARY TABLE tmp_heat_baseline (
  movie_id BIGINT PRIMARY KEY,
  base_score INT NOT NULL
) ENGINE=InnoDB;

INSERT INTO tmp_heat_baseline(movie_id, base_score)
SELECT m.id,
       COALESCE(
         (SELECT mh.heat_score
            FROM movie_heat mh
           WHERE mh.movie_id = m.id
           ORDER BY mh.heat_date DESC
           LIMIT 1),
         40 + MOD(m.id * 17, 45)
       )
FROM movie m;

DROP TEMPORARY TABLE IF EXISTS tmp_heat_rows;
CREATE TEMPORARY TABLE tmp_heat_rows ENGINE=InnoDB AS
WITH RECURSIVE dates AS (
  SELECT DATE('2026-08-11') AS heat_date
  UNION ALL
  SELECT DATE_ADD(heat_date, INTERVAL 1 DAY)
  FROM dates
  WHERE heat_date < DATE('2026-09-22')
)
SELECT b.movie_id,
       d.heat_date,
       LEAST(100, GREATEST(0,
         b.base_score + MOD(DATEDIFF(d.heat_date, '2026-08-11') + b.movie_id * 7, 11) - 5
       )) AS heat_score
FROM tmp_heat_baseline b
CROSS JOIN dates d;

INSERT INTO movie_heat(movie_id, heat_date, heat_score, heat_label, update_time)
SELECT movie_id,
       heat_date,
       heat_score,
       CASE
         WHEN heat_score >= 90 THEN CONVERT(0xE78886E6ACBE USING utf8mb4)
         WHEN heat_score >= 75 THEN CONVERT(0xE783ADE997A8 USING utf8mb4)
         WHEN heat_score >= 60 THEN CONVERT(0xE8BE83E783AD USING utf8mb4)
         WHEN heat_score >= 45 THEN CONVERT(0xE4B880E888AC USING utf8mb4)
         ELSE CONVERT(0xE586B7E997A8 USING utf8mb4)
       END,
       TIMESTAMP(heat_date, '23:59:00')
FROM tmp_heat_rows
ON DUPLICATE KEY UPDATE
  heat_score = VALUES(heat_score),
  heat_label = VALUES(heat_label),
  update_time = VALUES(update_time);

DROP TEMPORARY TABLE IF EXISTS tmp_heat_rows;
DROP TEMPORARY TABLE IF EXISTS tmp_heat_baseline;
