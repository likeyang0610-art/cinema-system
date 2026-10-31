USE DB;

DROP PROCEDURE IF EXISTS add_column_if_missing;
DELIMITER $$
CREATE PROCEDURE add_column_if_missing(IN table_name_value VARCHAR(64), IN column_name_value VARCHAR(64), IN column_definition TEXT)
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = table_name_value AND COLUMN_NAME = column_name_value
  ) THEN
    SET @ddl = CONCAT('ALTER TABLE `', table_name_value, '` ADD COLUMN ', column_definition);
    PREPARE stmt FROM @ddl;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
  END IF;
END$$
DELIMITER ;

CALL add_column_if_missing('user', 'gender', "`gender` VARCHAR(10) DEFAULT '保密' COMMENT '性别'");
CALL add_column_if_missing('user', 'age', "`age` INT DEFAULT NULL COMMENT '年龄'");
CALL add_column_if_missing('user', 'avatar_url', "`avatar_url` VARCHAR(255) DEFAULT NULL COMMENT '头像地址'");

CALL add_column_if_missing('coupon', 'coupon_type', "`coupon_type` VARCHAR(20) NOT NULL DEFAULT 'CASH' COMMENT 'CASH满减 DISCOUNT折扣'");
CALL add_column_if_missing('coupon', 'discount_rate', "`discount_rate` DECIMAL(4,2) DEFAULT NULL COMMENT '折扣率，如0.80'");
CALL add_column_if_missing('coupon', 'source_task_id', "`source_task_id` BIGINT DEFAULT NULL COMMENT '奖励任务ID'");

CALL add_column_if_missing('orders', 'original_price', "`original_price` DECIMAL(10,2) DEFAULT NULL COMMENT '优惠前金额'");
CALL add_column_if_missing('orders', 'discount_amount', "`discount_amount` DECIMAL(10,2) NOT NULL DEFAULT 0 COMMENT '优惠金额'");
CALL add_column_if_missing('orders', 'payment_method', "`payment_method` VARCHAR(20) DEFAULT NULL COMMENT 'WALLET WECHAT ALIPAY'");
CALL add_column_if_missing('orders', 'coupon_id', "`coupon_id` BIGINT DEFAULT NULL COMMENT '使用的优惠券'");

DROP PROCEDURE add_column_if_missing;

CREATE TABLE IF NOT EXISTS reward_task (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(100) NOT NULL,
  description VARCHAR(500) DEFAULT NULL,
  task_type VARCHAR(30) NOT NULL DEFAULT 'WATCH_COUNT' COMMENT 'PROFILE_COMPLETE/WATCH_COUNT/PURCHASE_COUNT/REVIEW_COUNT',
  reward_type VARCHAR(20) NOT NULL DEFAULT 'CASH',
  reward_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
  discount_rate DECIMAL(4,2) DEFAULT NULL,
  min_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
  target_count INT NOT NULL DEFAULT 1,
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  status TINYINT NOT NULL DEFAULT 1,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_reward_task_period_status (status, start_date, end_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='优惠券奖励任务';

CREATE TABLE IF NOT EXISTS user_task (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  task_id BIGINT NOT NULL,
  progress INT NOT NULL DEFAULT 0,
  status TINYINT NOT NULL DEFAULT 0 COMMENT '0进行中 1已完成已领取',
  complete_time DATETIME DEFAULT NULL,
  UNIQUE KEY uk_user_task (user_id, task_id),
  CONSTRAINT fk_user_task_user FOREIGN KEY (user_id) REFERENCES `user`(id),
  CONSTRAINT fk_user_task_task FOREIGN KEY (task_id) REFERENCES reward_task(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户任务进度';

CREATE TABLE IF NOT EXISTS wallet_transaction (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  transaction_type VARCHAR(20) NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  balance_after DECIMAL(10,2) NOT NULL,
  description VARCHAR(200) DEFAULT NULL,
  order_id BIGINT DEFAULT NULL,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_wallet_user_time (user_id, create_time),
  CONSTRAINT fk_wallet_user FOREIGN KEY (user_id) REFERENCES `user`(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='钱包收支流水';

ALTER TABLE reward_task MODIFY COLUMN status TINYINT NOT NULL DEFAULT 0 COMMENT '0未发布 1发布中 2终止中';

UPDATE orders SET original_price = total_price WHERE original_price IS NULL;
UPDATE coupon SET coupon_type = 'CASH' WHERE coupon_type IS NULL OR coupon_type = '';

UPDATE `user`
SET gender = IF(MOD(id, 2) = 0, '女', '男'),
    age = 17 + MOD(id * 7, 38)
WHERE role = 'user' AND (age IS NULL OR gender IS NULL OR gender NOT IN ('男', '女', '保密'));
UPDATE `user` SET gender = '保密', age = COALESCE(age, 32)
WHERE role = 'admin' AND (gender IS NULL OR gender NOT IN ('男', '女', '保密'));

INSERT INTO reward_task(title, description, task_type, reward_type, reward_amount, discount_rate, min_amount, target_count, start_date, end_date, status)
SELECT '完善个人资料', '填写姓名、邮箱、性别和年龄，领取观影优惠券', 'PROFILE_COMPLETE', 'CASH', 8.00, NULL, 30.00, 1, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 30 DAY), 1
WHERE NOT EXISTS (SELECT 1 FROM reward_task WHERE title = '完善个人资料');

INSERT INTO reward_task(title, description, task_type, reward_type, reward_amount, discount_rate, min_amount, target_count, start_date, end_date, status)
SELECT '本周观影打卡', '完成一次观影打卡，领取全场八五折券', 'WATCH_COUNT', 'DISCOUNT', 0.00, 0.85, 40.00, 1, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 30 DAY), 1
WHERE NOT EXISTS (SELECT 1 FROM reward_task WHERE title = '本周观影打卡');

INSERT INTO reward_task(title, description, task_type, reward_type, reward_amount, discount_rate, min_amount, target_count, start_date, end_date, status)
SELECT '电影评价达人', '参与影片评价互动，领取满减券', 'REVIEW_COUNT', 'CASH', 12.00, NULL, 60.00, 3, CURDATE(), DATE_ADD(CURDATE(), INTERVAL 30 DAY), 1
WHERE NOT EXISTS (SELECT 1 FROM reward_task WHERE title = '电影评价达人');
