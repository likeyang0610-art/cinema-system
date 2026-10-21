-- 延长《蜘蛛侠：崭新之日》上映档期至 2026-10-01，并补充未来排片。
-- 仅写入影片和场次数据，不创建订单、订单明细或座位占用记录。
USE DB;
SET NAMES utf8mb4;

START TRANSACTION;

UPDATE movie
SET offline_date = '2026-10-01',
    status = 1
WHERE id = 13
  AND title = '蜘蛛侠：崭新之日';

-- 每天 5 个影院场次，覆盖 09-27（含当天晚场）至 10-01。
-- 使用 NOT EXISTS 保证脚本重复执行时不会重复插入同一场次。
INSERT INTO session (movie_id, hall_id, show_time, price, status, schedule_source)
SELECT x.movie_id, x.hall_id, x.show_time, x.price, 1, 'manual_extension_20260927'
FROM (
    SELECT 13 AS movie_id, 1 AS hall_id, '2026-09-27 18:30:00' AS show_time, 50.40 AS price
    UNION ALL SELECT 13, 10, '2026-09-27 19:00:00', 50.40
    UNION ALL SELECT 13, 16, '2026-09-27 19:00:00', 50.40
    UNION ALL SELECT 13, 29, '2026-09-27 21:30:00', 50.40
    UNION ALL SELECT 13, 39, '2026-09-27 22:00:00', 50.40

    UNION ALL SELECT 13, 1, '2026-09-28 10:00:00', 41.40
    UNION ALL SELECT 13, 10, '2026-09-28 13:00:00', 45.00
    UNION ALL SELECT 13, 16, '2026-09-28 16:00:00', 45.00
    UNION ALL SELECT 13, 29, '2026-09-28 19:00:00', 50.40
    UNION ALL SELECT 13, 39, '2026-09-28 22:00:00', 50.40

    UNION ALL SELECT 13, 1, '2026-09-29 10:00:00', 41.40
    UNION ALL SELECT 13, 10, '2026-09-29 13:00:00', 45.00
    UNION ALL SELECT 13, 16, '2026-09-29 16:00:00', 45.00
    UNION ALL SELECT 13, 29, '2026-09-29 19:00:00', 50.40
    UNION ALL SELECT 13, 39, '2026-09-29 22:00:00', 50.40

    UNION ALL SELECT 13, 1, '2026-09-30 10:00:00', 41.40
    UNION ALL SELECT 13, 10, '2026-09-30 13:00:00', 45.00
    UNION ALL SELECT 13, 16, '2026-09-30 16:00:00', 45.00
    UNION ALL SELECT 13, 29, '2026-09-30 19:00:00', 50.40
    UNION ALL SELECT 13, 39, '2026-09-30 22:00:00', 50.40

    UNION ALL SELECT 13, 1, '2026-10-01 10:00:00', 41.40
    UNION ALL SELECT 13, 10, '2026-10-01 13:00:00', 45.00
    UNION ALL SELECT 13, 16, '2026-10-01 16:00:00', 45.00
    UNION ALL SELECT 13, 29, '2026-10-01 19:00:00', 50.40
    UNION ALL SELECT 13, 39, '2026-10-01 22:00:00', 50.40
) AS x
WHERE NOT EXISTS (
    SELECT 1
    FROM session s
    WHERE s.movie_id = x.movie_id
      AND s.hall_id = x.hall_id
      AND s.show_time = x.show_time
);

COMMIT;
