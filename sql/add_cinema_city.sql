-- 为已完成 add_cinemas.sql 升级的数据库补充城市信息；执行一次即可。
USE DB;
SET NAMES utf8mb4;

ALTER TABLE cinema ADD COLUMN city VARCHAR(50) NOT NULL DEFAULT '济南' COMMENT '所在城市' AFTER id;
ALTER TABLE cinema ADD INDEX idx_cinema_city (city);

UPDATE cinema SET
  city = '济南',
  name = CASE id
    WHEN 1 THEN '万达影城（魏家庄店）'
    WHEN 2 THEN '万象影城（济南万象城店）'
    ELSE name
  END,
  address = CASE id
    WHEN 1 THEN '市中区经四路 5 号万达广场 4 层'
    WHEN 2 THEN '历下区经十路 11111 号万象城 7 层'
    ELSE address
  END
WHERE id IN (1, 2);
