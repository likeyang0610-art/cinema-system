USE DB;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS movie_daily_sales_summary (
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
  CONSTRAINT fk_daily_summary_movie FOREIGN KEY (movie_id) REFERENCES movie(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='影片每日票房销量汇总';

-- Sales-summary rebuild is now performed by the Java maintenance service.
-- This migration only creates the summary table and does not install
-- database triggers or stored procedures.
SOURCE D:/Codex/cinema-system/sql/views.sql;
