-- 充值渠道记录（支付宝/微信），可重复执行
SET @column_exists := (
  SELECT COUNT(*) FROM information_schema.columns
  WHERE table_schema = DATABASE() AND table_name = 'wallet_transaction' AND column_name = 'payment_method'
);
SET @sql := IF(@column_exists = 0,
  'ALTER TABLE wallet_transaction ADD COLUMN payment_method VARCHAR(20) DEFAULT NULL COMMENT ''充值或支付渠道：WECHAT/ALIPAY/WALLET'' AFTER description',
  'SELECT 1');
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
