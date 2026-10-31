USE DB;
SET NAMES utf8mb4;
-- 命令行执行时请使用：mysql --default-character-set=utf8mb4 -uroot < add_reward_task_type_dates_20260902.sql

-- 为任务增加固定业务类型及有效期。脚本可重复执行，已存在的字段不会重复添加。
DROP PROCEDURE IF EXISTS add_task_column_if_missing;
DELIMITER $$
CREATE PROCEDURE add_task_column_if_missing(IN column_name_value VARCHAR(64), IN column_definition TEXT)
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'reward_task' AND COLUMN_NAME = column_name_value
  ) THEN
    SET @ddl = CONCAT('ALTER TABLE reward_task ADD COLUMN ', column_definition);
    PREPARE stmt FROM @ddl;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
  END IF;
END$$
DELIMITER ;

CALL add_task_column_if_missing('task_type', "`task_type` VARCHAR(30) NULL COMMENT 'PROFILE_COMPLETE/WATCH_COUNT/PURCHASE_COUNT/REVIEW_COUNT'");
CALL add_task_column_if_missing('start_date', "`start_date` DATE NULL COMMENT '任务开始日期'");
CALL add_task_column_if_missing('end_date', "`end_date` DATE NULL COMMENT '任务截止日期'");

-- 将现有任务迁移到固定类型；未能识别的历史任务按观影次数处理，管理员可重新编辑类型。
UPDATE reward_task
SET task_type = CASE
  -- 使用 HEX 比较，避免 mysql 客户端字符集设置影响中文匹配。
  WHEN HEX(title) = 'E5AE8CE59684E4B8AAE4BABAE8B584E69699' THEN 'PROFILE_COMPLETE'
  WHEN HEX(title) = 'E794B5E5BDB1E8AF84E4BBB7E8BEBEE4BABA' THEN 'REVIEW_COUNT'
  WHEN HEX(title) IN ('E69CACE591A8E8A782E5BDB1E68993E58DA1', 'E69CACE69C88E8A782E5BDB1E68993E58DA1') THEN 'WATCH_COUNT'
  WHEN title LIKE '%购票%' OR title LIKE '%买票%' OR title LIKE '%购买%' THEN 'PURCHASE_COUNT'
  ELSE 'WATCH_COUNT'
END
WHERE task_type IS NULL OR task_type = '';

UPDATE reward_task
SET start_date = COALESCE(start_date, DATE(create_time)),
    end_date = COALESCE(end_date, DATE_ADD(DATE(create_time), INTERVAL 30 DAY))
WHERE start_date IS NULL OR end_date IS NULL;

ALTER TABLE reward_task
  MODIFY COLUMN task_type VARCHAR(30) NOT NULL DEFAULT 'WATCH_COUNT' COMMENT 'PROFILE_COMPLETE/WATCH_COUNT/PURCHASE_COUNT/REVIEW_COUNT',
  MODIFY COLUMN start_date DATE NOT NULL COMMENT '任务开始日期',
  MODIFY COLUMN end_date DATE NOT NULL COMMENT '任务截止日期';

DROP PROCEDURE IF EXISTS add_task_index_if_missing;
DELIMITER $$
CREATE PROCEDURE add_task_index_if_missing()
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'reward_task' AND INDEX_NAME = 'idx_reward_task_period_status'
  ) THEN
    ALTER TABLE reward_task ADD INDEX idx_reward_task_period_status (status, start_date, end_date);
  END IF;
END$$
DELIMITER ;
CALL add_task_index_if_missing();
DROP PROCEDURE add_task_index_if_missing;

DROP PROCEDURE add_task_column_if_missing;
