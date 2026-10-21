USE DB;
SET NAMES utf8mb4;

-- 保留每部影片原有的上映周期，统一调整为 2026-08-22 上映。
UPDATE movie
SET offline_date = DATE_ADD('2026-08-22', INTERVAL DATEDIFF(offline_date, release_date) DAY),
    release_date = '2026-08-22',
    status = 1
WHERE id IN (13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,29,31,32,33,34,35,36,37,38,40,41,42,43,44,45,46,47,48);

-- 恢复这批影片新档期内的未来排片；历史场次仍保持已结束。
UPDATE session s
JOIN movie m ON m.id = s.movie_id
SET s.status = 1
WHERE s.movie_id IN (13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,29,31,32,33,34,35,36,37,38,40,41,42,43,44,45,46,47,48)
  AND s.show_time > NOW()
  AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date;

-- 新下架日之后的场次保留记录但停售，防止绕过页面购票。
UPDATE session s
JOIN movie m ON m.id = s.movie_id
SET s.status = 0
WHERE s.movie_id IN (13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,29,31,32,33,34,35,36,37,38,40,41,42,43,44,45,46,47,48)
  AND (DATE(s.show_time) < m.release_date OR DATE(s.show_time) > m.offline_date);
