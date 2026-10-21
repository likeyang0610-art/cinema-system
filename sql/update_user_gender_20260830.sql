-- 为演示数据补充用户性别，并规范系统种子账号的未知值。
-- 性别仅用于受众统计展示；影片类型通过订单→场次→影片关联参与统计，不改变购票流程。
USE DB;

START TRANSACTION;

-- 普通演示账号采用男女均衡分布，避免受众图表长期显示大量未知。
UPDATE `user`
SET gender = CASE
  WHEN MOD(id, 2) = 1 THEN CONVERT(0xE794B7 USING utf8mb4)
  ELSE CONVERT(0xE5A5B3 USING utf8mb4)
END
WHERE username REGEXP '^u[0-9]{3}$';

-- 保留一个真实用户未填写性别，用于保留“未知”样本，避免统计结果过于理想化。
UPDATE `user` SET gender = NULL WHERE username = 'u015';

-- stats_seed 是批量统计用的系统种子账号，受众统计会按影片类型对其订单做性别模拟；账号本身保留保密状态。
UPDATE `user` SET gender = CONVERT(0xE4BF9DE5AF86 USING utf8mb4) WHERE username = 'stats_seed';

COMMIT;
