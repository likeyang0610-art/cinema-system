-- 为已完成影院迁移的数据库补充猫眼式筛选字段；执行一次即可。
USE DB;
SET NAMES utf8mb4;

ALTER TABLE cinema ADD COLUMN brand VARCHAR(50) DEFAULT NULL COMMENT '影院品牌' AFTER city;
ALTER TABLE cinema ADD COLUMN district VARCHAR(50) DEFAULT NULL COMMENT '行政区' AFTER brand;

UPDATE cinema SET
  brand = CASE id WHEN 1 THEN '万达影城' WHEN 2 THEN '万象影城' ELSE brand END,
  district = CASE id WHEN 1 THEN '市中区' WHEN 2 THEN '历下区' ELSE district END
WHERE id IN (1, 2);
