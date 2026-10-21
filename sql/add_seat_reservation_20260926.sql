-- 将座位占用从 session/seat FOR UPDATE 改为基于唯一键的原子预占。
-- 适用于已经执行过 schema.sql 的现有数据库；表和预占数据均可安全重跑。
USE DB;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS seat_reservation (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  session_id  BIGINT NOT NULL COMMENT '场次ID',
  seat_id     BIGINT NOT NULL COMMENT '座位ID',
  order_id    BIGINT NOT NULL COMMENT '占用该座位的订单ID',
  expire_time DATETIME DEFAULT NULL COMMENT '待支付预占截止时间，已支付后仅作历史字段',
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_reservation_session_seat (session_id, seat_id),
  UNIQUE KEY uk_reservation_order_seat (order_id, seat_id),
  INDEX idx_reservation_order (order_id),
  INDEX idx_reservation_expire (expire_time),
  CONSTRAINT fk_reservation_session FOREIGN KEY (session_id) REFERENCES session(id),
  CONSTRAINT fk_reservation_seat FOREIGN KEY (seat_id) REFERENCES seat(id),
  CONSTRAINT fk_reservation_order FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='场次座位原子预占表';

-- 为已有的有效订单补建预占记录，使升级前已售/待支付座位继续受到新唯一键保护。
-- 正常数据下每个场次座位只会出现一条；INSERT IGNORE 让迁移可以安全重跑。
INSERT IGNORE INTO seat_reservation(session_id, seat_id, order_id, expire_time, create_time)
SELECT o.session_id, oi.seat_id, o.id, o.expire_time, COALESCE(o.create_time, NOW())
FROM order_item oi
JOIN orders o ON o.id = oi.order_id
WHERE o.status IN (0, 1) AND oi.status = 0;
