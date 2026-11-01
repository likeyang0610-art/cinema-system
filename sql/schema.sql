-- =============================================
-- 影院系统数据库设计 (MySQL 8.0)
-- 库: DB   字符集: utf8mb4
-- =============================================
USE DB;
SET NAMES utf8mb4;

DROP TABLE IF EXISTS concert_ticket_tier;
DROP TABLE IF EXISTS concert_session;
DROP TABLE IF EXISTS concert_event;
DROP TABLE IF EXISTS concert_artist_member;
DROP TABLE IF EXISTS concert_artist;
DROP TABLE IF EXISTS concert_agency;
DROP TABLE IF EXISTS user_task;
DROP TABLE IF EXISTS user_movie_favorite;
DROP TABLE IF EXISTS wallet_transaction;
DROP TABLE IF EXISTS reward_task;
DROP TABLE IF EXISTS order_item;
DROP TABLE IF EXISTS seat_reservation;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS movie_daily_sales_summary;
DROP TABLE IF EXISTS session;
DROP TABLE IF EXISTS coupon;
DROP TABLE IF EXISTS review;
DROP TABLE IF EXISTS movie_heat;
DROP TABLE IF EXISTS seat;
DROP TABLE IF EXISTS movie;
DROP TABLE IF EXISTS hall;
DROP TABLE IF EXISTS cinema;
DROP TABLE IF EXISTS `user`;

-- 1. 影片表
CREATE TABLE movie (
  id           BIGINT AUTO_INCREMENT PRIMARY KEY,
  title        VARCHAR(100) NOT NULL COMMENT '片名',
  genre        VARCHAR(50)  DEFAULT NULL COMMENT '类型',
  language     VARCHAR(10)  NOT NULL DEFAULT '中文' COMMENT '语言：中文/其他',
  duration     INT          DEFAULT NULL COMMENT '时长(分钟)',
  director     VARCHAR(50)  DEFAULT NULL COMMENT '导演',
  actors       VARCHAR(200) DEFAULT NULL COMMENT '主演',
  release_date DATE         DEFAULT NULL COMMENT '上映日期',
  offline_date DATE         DEFAULT NULL COMMENT '下架日期（含当天）',
  base_price   DECIMAL(10,2) DEFAULT 0 COMMENT '基础票价',
  description  TEXT         COMMENT '简介',
  poster_url   VARCHAR(255) DEFAULT NULL COMMENT '海报URL',
  status       TINYINT      DEFAULT 1 COMMENT '0已下映 1正在热映 2即将上映',
  INDEX idx_movie_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影片表';

-- 影片热度表（用于控制影院覆盖率和场次数量）
CREATE TABLE movie_heat (
  movie_id    BIGINT NOT NULL,
  heat_date   DATE NOT NULL DEFAULT (CURRENT_DATE) COMMENT '热度日期',
  heat_score  INT NOT NULL COMMENT '综合热度，0-100',
  heat_label  VARCHAR(20) NOT NULL COMMENT '热度等级',
  update_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (movie_id, heat_date),
  INDEX idx_movie_heat_date (heat_date, movie_id),
  FOREIGN KEY (movie_id) REFERENCES movie(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影片排片热度';

-- 每日影片销售汇总表：受控冗余，用于避免统计查询反复扫描订单明细。
CREATE TABLE movie_daily_sales_summary (
  stat_date             DATE NOT NULL COMMENT '支付日期',
  movie_id              BIGINT NOT NULL COMMENT '影片ID',
  order_count           BIGINT NOT NULL DEFAULT 0,
  ticket_count          BIGINT NOT NULL DEFAULT 0,
  presale_ticket_count  BIGINT NOT NULL DEFAULT 0,
  regular_ticket_count  BIGINT NOT NULL DEFAULT 0,
  box_office            DECIMAL(18,2) NOT NULL DEFAULT 0,
  presale_box_office    DECIMAL(18,2) NOT NULL DEFAULT 0,
  regular_box_office    DECIMAL(18,2) NOT NULL DEFAULT 0,
  refund_count          BIGINT NOT NULL DEFAULT 0,
  refund_amount         DECIMAL(18,2) NOT NULL DEFAULT 0,
  update_time           DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (stat_date, movie_id),
  INDEX idx_daily_summary_movie (movie_id, stat_date),
  FOREIGN KEY (movie_id) REFERENCES movie(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影片每日票房销量汇总';

-- 2. 影院表
CREATE TABLE cinema (
  id       BIGINT AUTO_INCREMENT PRIMARY KEY,
  city     VARCHAR(50) NOT NULL COMMENT '所在城市',
  brand    VARCHAR(50) DEFAULT NULL COMMENT '影院品牌',
  district VARCHAR(50) DEFAULT NULL COMMENT '行政区',
  name     VARCHAR(100) NOT NULL COMMENT '影院名称',
  address  VARCHAR(200) DEFAULT NULL COMMENT '影院地址',
  phone    VARCHAR(30)  DEFAULT NULL COMMENT '联系电话',
  INDEX idx_cinema_city (city)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影院表';

-- 3. 影厅表
CREATE TABLE hall (
  id        BIGINT AUTO_INCREMENT PRIMARY KEY,
  cinema_id BIGINT NOT NULL COMMENT '所属影院ID',
  name      VARCHAR(50) NOT NULL COMMENT '影厅名',
  hall_type VARCHAR(20) DEFAULT '普通' COMMENT '类型: IMAX/3D/普通',
  rows_no   INT NOT NULL COMMENT '排数',
  cols_no   INT NOT NULL COMMENT '每排座位数',
  capacity  INT NOT NULL COMMENT '总座位数',
  FOREIGN KEY (cinema_id) REFERENCES cinema(id),
  INDEX idx_hall_cinema (cinema_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影厅表';

-- 4. 场次表
CREATE TABLE session (
  id         BIGINT AUTO_INCREMENT PRIMARY KEY,
  movie_id   BIGINT NOT NULL COMMENT '影片ID',
  hall_id    BIGINT NOT NULL COMMENT '影厅ID',
  show_time  DATETIME NOT NULL COMMENT '放映时间',
  price      DECIMAL(10,2) NOT NULL COMMENT '该场票价',
  status     TINYINT DEFAULT 1 COMMENT '1可售 0已结束/停售',
  schedule_source VARCHAR(30) DEFAULT NULL COMMENT '排片来源',
  FOREIGN KEY (movie_id) REFERENCES movie(id),
  FOREIGN KEY (hall_id) REFERENCES hall(id),
  INDEX idx_session_movie (movie_id),
  INDEX idx_session_time (show_time),
  INDEX idx_session_status_time_movie (status, show_time, movie_id, hall_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='场次表';

-- 5. 座位表
CREATE TABLE seat (
  id       BIGINT AUTO_INCREMENT PRIMARY KEY,
  hall_id  BIGINT NOT NULL COMMENT '影厅ID',
  row_no   INT NOT NULL COMMENT '排号',
  col_no   INT NOT NULL COMMENT '列号',
  seat_type VARCHAR(20) DEFAULT '普通' COMMENT '普通/情侣/无障碍',
  UNIQUE KEY uk_seat (hall_id, row_no, col_no),
  FOREIGN KEY (hall_id) REFERENCES hall(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='座位表';

-- 6. 用户表
CREATE TABLE `user` (
  id            BIGINT AUTO_INCREMENT PRIMARY KEY,
  username      VARCHAR(50) NOT NULL UNIQUE COMMENT '用户名',
  password      VARCHAR(100) NOT NULL COMMENT '密码(加密存储)',
  real_name     VARCHAR(50) DEFAULT NULL COMMENT '姓名',
  phone         VARCHAR(20) DEFAULT NULL COMMENT '手机号',
  email         VARCHAR(100) DEFAULT NULL COMMENT '邮箱',
  gender        VARCHAR(10) DEFAULT '保密' COMMENT '性别',
  age           INT DEFAULT NULL COMMENT '年龄',
  avatar_url    VARCHAR(255) DEFAULT NULL COMMENT '头像地址',
  balance       DECIMAL(10,2) DEFAULT 0 COMMENT '账户余额',
  points        INT DEFAULT 0 COMMENT '积分',
  register_time DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '注册时间',
  status        TINYINT DEFAULT 1 COMMENT '1正常 0禁用',
  role          VARCHAR(10) NOT NULL DEFAULT 'user' COMMENT '角色: user普通用户 admin管理员'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

-- 用户影片收藏关系表
CREATE TABLE user_movie_favorite (
  user_id     BIGINT NOT NULL,
  movie_id    BIGINT NOT NULL,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, movie_id),
  INDEX idx_favorite_movie (movie_id, create_time),
  FOREIGN KEY (user_id) REFERENCES `user`(id) ON DELETE CASCADE,
  FOREIGN KEY (movie_id) REFERENCES movie(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户影片收藏';

-- 7. 订单表
CREATE TABLE orders (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  order_no    VARCHAR(32) NOT NULL UNIQUE COMMENT '订单号',
  user_id     BIGINT NOT NULL COMMENT '用户ID',
  session_id  BIGINT DEFAULT NULL COMMENT '电影场次ID',
  order_type VARCHAR(20) NOT NULL DEFAULT 'MOVIE',
  concert_session_id BIGINT DEFAULT NULL,
  ticket_tier_id BIGINT DEFAULT NULL,
  quantity INT NOT NULL DEFAULT 1,
  original_price DECIMAL(10,2) DEFAULT NULL COMMENT '优惠前金额',
  discount_amount DECIMAL(10,2) NOT NULL DEFAULT 0 COMMENT '优惠金额',
  total_price DECIMAL(10,2) NOT NULL COMMENT '总价',
  payment_method VARCHAR(20) DEFAULT NULL COMMENT 'WALLET/WECHAT/ALIPAY',
  coupon_id   BIGINT DEFAULT NULL COMMENT '使用的优惠券ID',
  status      TINYINT DEFAULT 0 COMMENT '0待支付 1已支付 2已取消 3已退票',
  create_time DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '下单时间',
  expire_time DATETIME DEFAULT NULL COMMENT '待支付锁座截止时间（默认下单后15分钟）',
  pay_time    DATETIME DEFAULT NULL COMMENT '支付时间',
  order_source VARCHAR(40) DEFAULT NULL COMMENT '订单来源',
  FOREIGN KEY (user_id) REFERENCES `user`(id),
  FOREIGN KEY (session_id) REFERENCES session(id),
  INDEX idx_order_user (user_id),
  INDEX idx_order_session (session_id),
  INDEX idx_order_status (status),
  INDEX idx_order_source (order_source),
  INDEX idx_orders_status_pay_time_session (status, pay_time, session_id),
  INDEX idx_orders_status_create_time_session (status, create_time, session_id)
  ,INDEX idx_orders_pending_expire (status, expire_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单表';

-- 8. 座位预占表：以场次+座位的联合唯一键完成原子锁座。
-- 预占记录与订单在同一事务中创建；释放座位时物理删除该记录，
-- 这样过期/取消后的座位可以再次通过 INSERT 竞争。
CREATE TABLE seat_reservation (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  session_id  BIGINT DEFAULT NULL COMMENT '电影场次ID',
  order_type VARCHAR(20) NOT NULL DEFAULT 'MOVIE',
  concert_session_id BIGINT DEFAULT NULL,
  ticket_tier_id BIGINT DEFAULT NULL,
  quantity INT NOT NULL DEFAULT 1,
  seat_id     BIGINT NOT NULL COMMENT '座位ID',
  order_id    BIGINT NOT NULL COMMENT '占用该座位的订单ID',
  expire_time DATETIME DEFAULT NULL COMMENT '待支付预占截止时间，已支付后仅作历史字段',
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uk_reservation_session_seat (session_id, seat_id),
  UNIQUE KEY uk_reservation_order_seat (order_id, seat_id),
  INDEX idx_reservation_order (order_id),
  INDEX idx_reservation_expire (expire_time),
  FOREIGN KEY (session_id) REFERENCES session(id),
  FOREIGN KEY (seat_id) REFERENCES seat(id),
  FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='场次座位原子预占表';

-- 9. 订单明细表 (每张票一条)
CREATE TABLE order_item (
  id         BIGINT AUTO_INCREMENT PRIMARY KEY,
  order_id   BIGINT NOT NULL COMMENT '订单ID',
  seat_id    BIGINT NOT NULL COMMENT '座位ID',
  price      DECIMAL(10,2) NOT NULL COMMENT '成交价',
  status     TINYINT NOT NULL DEFAULT 0 COMMENT '0有效 1已退票',
  FOREIGN KEY (order_id) REFERENCES orders(id),
  FOREIGN KEY (seat_id) REFERENCES seat(id),
  UNIQUE KEY uk_item_seat (order_id, seat_id),
  INDEX idx_order_item_order_status (order_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='订单明细表';

-- 9. 优惠券表
CREATE TABLE coupon (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id     BIGINT NOT NULL COMMENT '用户ID',
  name        VARCHAR(50) NOT NULL COMMENT '券名',
  coupon_type VARCHAR(20) NOT NULL DEFAULT 'CASH' COMMENT 'CASH满减 DISCOUNT折扣',
  amount      DECIMAL(10,2) NOT NULL COMMENT '面额',
  discount_rate DECIMAL(4,2) DEFAULT NULL COMMENT '折扣率',
  min_amount  DECIMAL(10,2) DEFAULT 0 COMMENT '最低消费',
  expire_time DATE DEFAULT NULL COMMENT '过期日期',
  status      TINYINT DEFAULT 0 COMMENT '0未使用 1已使用 2已过期',
  source_task_id BIGINT DEFAULT NULL COMMENT '奖励任务ID',
  FOREIGN KEY (user_id) REFERENCES `user`(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='优惠券表';

-- 10. 优惠券奖励任务
CREATE TABLE reward_task (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(100) NOT NULL,
  description VARCHAR(500) DEFAULT NULL,
  task_type VARCHAR(30) NOT NULL DEFAULT 'WATCH_COUNT' COMMENT 'PROFILE_COMPLETE/WATCH_COUNT/PURCHASE_COUNT/REVIEW_COUNT',
  reward_type VARCHAR(20) NOT NULL DEFAULT 'CASH',
  reward_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
  discount_rate DECIMAL(4,2) DEFAULT NULL,
  min_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
  target_count INT NOT NULL DEFAULT 1,
  start_date DATE NOT NULL COMMENT '任务开始日期',
  end_date DATE NOT NULL COMMENT '任务截止日期',
  status TINYINT NOT NULL DEFAULT 0 COMMENT '0未发布 1发布中 2终止中',
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_reward_task_period_status (status, start_date, end_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='优惠券奖励任务';

-- 11. 用户任务进度
CREATE TABLE user_task (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  task_id BIGINT NOT NULL,
  progress INT NOT NULL DEFAULT 0,
  status TINYINT NOT NULL DEFAULT 0,
  complete_time DATETIME DEFAULT NULL,
  UNIQUE KEY uk_user_task (user_id, task_id),
  FOREIGN KEY (user_id) REFERENCES `user`(id),
  FOREIGN KEY (task_id) REFERENCES reward_task(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户任务进度';

-- 12. 钱包流水
CREATE TABLE wallet_transaction (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  transaction_type VARCHAR(20) NOT NULL,
  amount DECIMAL(10,2) NOT NULL,
  balance_after DECIMAL(10,2) NOT NULL,
  description VARCHAR(200) DEFAULT NULL,
  payment_method VARCHAR(20) DEFAULT NULL COMMENT '充值或支付渠道：WECHAT/ALIPAY/WALLET',
  order_id BIGINT DEFAULT NULL,
  create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_wallet_user_time (user_id, create_time),
  FOREIGN KEY (user_id) REFERENCES `user`(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='钱包收支流水';

-- 13. 评价表
CREATE TABLE review (
  id          BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id     BIGINT NOT NULL COMMENT '用户ID',
  movie_id    BIGINT NOT NULL COMMENT '影片ID',
  rating      TINYINT DEFAULT 5 COMMENT '评分1-5',
  content     VARCHAR(500) DEFAULT NULL COMMENT '内容',
  create_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  review_source VARCHAR(40) DEFAULT NULL COMMENT '评价来源',
  FOREIGN KEY (user_id) REFERENCES `user`(id),
  FOREIGN KEY (movie_id) REFERENCES movie(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='评价表';

-- 演唱会增量：可在已有影院数据库执行，保留原有数据；可重复执行。
USE DB;
CREATE TABLE IF NOT EXISTS concert_agency (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, owner_id BIGINT NOT NULL UNIQUE,
 name VARCHAR(100) NOT NULL, license_no VARCHAR(64) NOT NULL UNIQUE,
 contact_name VARCHAR(50) NOT NULL, contact_phone VARCHAR(30) NOT NULL,
 status VARCHAR(20) NOT NULL DEFAULT 'PENDING', review_note VARCHAR(500),
 reviewer_id BIGINT, reviewed_at DATETIME, created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (owner_id) REFERENCES `user`(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS concert_artist (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, agency_id BIGINT NOT NULL,
 name VARCHAR(100) NOT NULL, introduction VARCHAR(2000),
 FOREIGN KEY (agency_id) REFERENCES concert_agency(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS concert_artist_member (
 artist_id BIGINT NOT NULL, user_id BIGINT NOT NULL, PRIMARY KEY (artist_id,user_id),
 FOREIGN KEY (artist_id) REFERENCES concert_artist(id), FOREIGN KEY (user_id) REFERENCES `user`(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS concert_event (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, artist_id BIGINT NOT NULL,
 title VARCHAR(150) NOT NULL, description TEXT, poster_url VARCHAR(500),
 status VARCHAR(20) NOT NULL DEFAULT 'DRAFT', created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (artist_id) REFERENCES concert_artist(id), INDEX idx_event_status (status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS concert_session (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, event_id BIGINT NOT NULL,
 city VARCHAR(50) NOT NULL, venue VARCHAR(150) NOT NULL, show_time DATETIME NOT NULL,
 sale_start DATETIME NOT NULL, sale_end DATETIME NOT NULL, status VARCHAR(20) NOT NULL DEFAULT 'OPEN',
 FOREIGN KEY (event_id) REFERENCES concert_event(id), INDEX idx_concert_show (show_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE IF NOT EXISTS concert_ticket_tier (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, session_id BIGINT NOT NULL,
 name VARCHAR(60) NOT NULL, price DECIMAL(10,2) NOT NULL,
 capacity INT NOT NULL, remaining INT NOT NULL,
 FOREIGN KEY (session_id) REFERENCES concert_session(id), UNIQUE KEY uk_tier_name (session_id,name),
 CHECK (price > 0), CHECK (remaining >= 0 AND remaining <= capacity)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
