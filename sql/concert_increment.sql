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

DROP PROCEDURE IF EXISTS concert_add_order_column;
DELIMITER $$
CREATE PROCEDURE concert_add_order_column(IN col_name VARCHAR(64), IN col_def TEXT)
BEGIN
 IF NOT EXISTS (SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=DATABASE()
                AND TABLE_NAME='orders' AND COLUMN_NAME=col_name) THEN
   SET @concert_ddl=CONCAT('ALTER TABLE orders ADD COLUMN ',col_def);
   PREPARE concert_stmt FROM @concert_ddl; EXECUTE concert_stmt; DEALLOCATE PREPARE concert_stmt;
 END IF;
END$$
DELIMITER ;
CALL concert_add_order_column('order_type', "order_type VARCHAR(20) NOT NULL DEFAULT 'MOVIE'");
CALL concert_add_order_column('concert_session_id', 'concert_session_id BIGINT DEFAULT NULL');
CALL concert_add_order_column('ticket_tier_id', 'ticket_tier_id BIGINT DEFAULT NULL');
CALL concert_add_order_column('quantity', 'quantity INT NOT NULL DEFAULT 1');
ALTER TABLE orders MODIFY COLUMN session_id BIGINT NULL COMMENT '电影场次，演唱会订单为空';
DROP PROCEDURE concert_add_order_column;
