-- 为已部署数据库补充“影院”实体；执行一次即可。
USE DB;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS cinema (
  id       BIGINT AUTO_INCREMENT PRIMARY KEY,
  city     VARCHAR(50) NOT NULL COMMENT '所在城市',
  brand    VARCHAR(50) DEFAULT NULL COMMENT '影院品牌',
  district VARCHAR(50) DEFAULT NULL COMMENT '行政区',
  name     VARCHAR(100) NOT NULL COMMENT '影院名称',
  address  VARCHAR(200) DEFAULT NULL COMMENT '影院地址',
  phone    VARCHAR(30)  DEFAULT NULL COMMENT '联系电话',
  INDEX idx_cinema_city (city)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影院表';

INSERT IGNORE INTO cinema (id,city,brand,district,name,address,phone) VALUES
  (1,'济南','万达影城','市中区','万达影城（魏家庄店）','市中区经四路 5 号万达广场 4 层','400-080-6666'),
  (2,'济南','万象影城','历下区','万象影城（济南万象城店）','历下区经十路 11111 号万象城 7 层','400-080-6666');

-- 当前 MySQL 版本不支持 ADD COLUMN IF NOT EXISTS；本脚本设计为只执行一次。
ALTER TABLE hall ADD COLUMN cinema_id BIGINT NULL COMMENT '所属影院ID' AFTER id;
UPDATE hall SET cinema_id = CASE WHEN id IN (1, 2) THEN 1 WHEN id IN (3, 4) THEN 2 ELSE cinema_id END
WHERE cinema_id IS NULL;
ALTER TABLE hall MODIFY COLUMN cinema_id BIGINT NOT NULL;

SET @fk_exists = (SELECT COUNT(*) FROM information_schema.TABLE_CONSTRAINTS
  WHERE CONSTRAINT_SCHEMA = DATABASE() AND TABLE_NAME = 'hall' AND CONSTRAINT_NAME = 'fk_hall_cinema');
SET @sql = IF(@fk_exists = 0,
  'ALTER TABLE hall ADD CONSTRAINT fk_hall_cinema FOREIGN KEY (cinema_id) REFERENCES cinema(id)',
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @idx_exists = (SELECT COUNT(*) FROM information_schema.STATISTICS
  WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'hall' AND INDEX_NAME = 'idx_hall_cinema');
SET @sql = IF(@idx_exists = 0, 'ALTER TABLE hall ADD INDEX idx_hall_cinema (cinema_id)', 'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
