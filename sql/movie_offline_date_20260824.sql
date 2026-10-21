USE DB;
SET NAMES utf8mb4;

-- 当前库如果尚无下架日期列，先增加。
SET @has_offline_date = (
  SELECT COUNT(*) FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'movie' AND COLUMN_NAME = 'offline_date'
);
SET @ddl = IF(@has_offline_date = 0,
  'ALTER TABLE movie ADD COLUMN offline_date DATE DEFAULT NULL COMMENT ''下架日期（含当天）'' AFTER release_date',
  'SELECT 1');
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- 待映影片中原始数据缺少上映日的，以影片 ID 生成稳定的未来档期。
-- 重复执行不会改变已有档期。
UPDATE movie
SET release_date = DATE_ADD(CURDATE(), INTERVAL (1 + MOD(CRC32(CONCAT('release-', id)), 180)) DAY)
WHERE release_date IS NULL;

-- 上映日计为第 1 天，下架日也可购票；总上映周期为 25–40 天。
-- 热度越高，基础周期越长；CRC32 只提供小幅、稳定的影片间差异。
UPDATE movie m
LEFT JOIN movie_heat mh ON mh.movie_id = m.id
SET m.offline_date = DATE_ADD(
  m.release_date,
  INTERVAL (
    LEAST(40, GREATEST(25,
      25 + ROUND(COALESCE(mh.heat_score, 50) / 100 * 12)
         + MOD(CRC32(CONCAT('offline-', m.id)), 4)
    )) - 1
  ) DAY
)
WHERE m.release_date IS NOT NULL;

-- 保留超出新档期的历史排片，但停止售票。
UPDATE session s
JOIN movie m ON m.id = s.movie_id
SET s.status = 0
WHERE s.status = 1
  AND (DATE(s.show_time) < m.release_date OR DATE(s.show_time) > m.offline_date);

-- 档期已过的影片同步标记为已下映，数据仍完整保留。
UPDATE movie
SET status = 0
WHERE status = 1 AND offline_date < CURDATE();
