-- 让历史热度曲线更接近真实波动：适当下移整体分布，允许低热度影片降到 10，
-- 同时叠加周期波动、短期扰动和轻微趋势；不改变 movie_heat 表结构。
USE DB;
SET NAMES utf8mb4;

START TRANSACTION;

DROP TEMPORARY TABLE IF EXISTS tmp_heat_average;
CREATE TEMPORARY TABLE tmp_heat_average (
  movie_id BIGINT PRIMARY KEY,
  base_score DECIMAL(8,2) NOT NULL
) ENGINE=InnoDB;

INSERT INTO tmp_heat_average(movie_id, base_score)
SELECT movie_id, AVG(heat_score)
FROM movie_heat
WHERE heat_date BETWEEN '2026-08-11' AND '2026-09-22'
GROUP BY movie_id;

UPDATE movie_heat mh
JOIN tmp_heat_average b ON b.movie_id = mh.movie_id
SET mh.heat_score = LEAST(100, GREATEST(10, ROUND(
      b.base_score - 8
      + 10 * SIN((DATEDIFF(mh.heat_date, '2026-08-11') + mh.movie_id * 0.23) / 3.7)
      + 6 * SIN((DATEDIFF(mh.heat_date, '2026-08-11') + mh.movie_id * 0.11) / 1.9)
      + (MOD(mh.movie_id * 37 + DATEDIFF(mh.heat_date, '2026-08-11') * 97
             + FLOOR(DATEDIFF(mh.heat_date, '2026-08-11') / 4) * 17, 15) - 7)
      + (DATEDIFF(mh.heat_date, '2026-08-11') - 21) * 0.18
    ))) ,
    mh.update_time = TIMESTAMP(mh.heat_date, '23:59:00')
WHERE mh.heat_date BETWEEN '2026-08-11' AND '2026-09-22';

UPDATE movie_heat
SET heat_label = CASE
  WHEN heat_score >= 90 THEN CONVERT(0xE78886E6ACBE USING utf8mb4)
  WHEN heat_score >= 75 THEN CONVERT(0xE783ADE997A8 USING utf8mb4)
  WHEN heat_score >= 60 THEN CONVERT(0xE8BE83E783AD USING utf8mb4)
  WHEN heat_score >= 45 THEN CONVERT(0xE4B880E888AC USING utf8mb4)
  ELSE CONVERT(0xE586B7E997A8 USING utf8mb4)
END
WHERE heat_date BETWEEN '2026-08-11' AND '2026-09-22';

DROP TEMPORARY TABLE IF EXISTS tmp_heat_average;
COMMIT;
