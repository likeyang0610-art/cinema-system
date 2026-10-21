-- ============================================================
-- 影院售票系统 数据库视图 (views.sql)
-- 说明：这些视图用于统计分析和演示"视图"数据库对象的综合运用
-- ============================================================

-- 1. 影片票房统计视图：每部电影的订单数、票房收入（按已支付订单统计）
CREATE OR REPLACE VIEW v_movie_box_office AS
SELECT m.id            AS movie_id,
       m.title         AS movie_title,
       COALESCE(SUM(d.order_count), 0) AS order_count,
       COALESCE(SUM(d.ticket_count), 0) AS ticket_count,
       COALESCE(SUM(d.presale_ticket_count), 0) AS presale_ticket_count,
       COALESCE(SUM(d.regular_ticket_count), 0) AS regular_ticket_count,
       COALESCE(SUM(d.box_office), 0) AS box_office,
       COALESCE(SUM(d.presale_box_office), 0) AS presale_box_office,
       COALESCE(SUM(d.regular_box_office), 0) AS regular_box_office,
       COALESCE(SUM(d.refund_count), 0) AS refund_count,
       COALESCE(SUM(d.refund_amount), 0) AS refund_amount
FROM movie m
LEFT JOIN movie_daily_sales_summary d ON d.movie_id = m.id
GROUP BY m.id, m.title;

-- 5. 影片按日销售视图：供“按影片查看不同日期”统计直接使用
CREATE OR REPLACE VIEW v_movie_daily_sales AS
SELECT d.stat_date,
       d.movie_id,
       m.title AS movie_title,
       d.order_count,
       d.ticket_count,
       d.presale_ticket_count,
       d.regular_ticket_count,
       d.box_office,
       d.presale_box_office,
       d.regular_box_office,
       d.refund_count,
       d.refund_amount
FROM movie_daily_sales_summary d
JOIN movie m ON m.id = d.movie_id;

-- 2. 影片评分视图：每部电影的评价数、平均评分
CREATE OR REPLACE VIEW v_movie_rating AS
SELECT m.id   AS movie_id,
       m.title AS movie_title,
       COUNT(r.id) AS review_count,
       COALESCE(ROUND(AVG(r.rating), 1), 0) AS avg_rating
FROM movie m
LEFT JOIN review r ON r.movie_id = m.id
GROUP BY m.id, m.title;

-- 3. 场次上座率视图：每个场次的已售座位数、上座率（含待支付/已支付）
CREATE OR REPLACE VIEW v_session_occupancy AS
SELECT s.id AS session_id,
       m.title AS movie_title,
       h.name  AS hall_name,
       h.capacity AS capacity,
       s.show_time AS show_time,
       s.price AS price,
       COUNT(DISTINCT CASE WHEN o.status IN (0,1) AND oi.status = 0 THEN oi.id END) AS sold_seats,
       ROUND(COUNT(DISTINCT CASE WHEN o.status IN (0,1) AND oi.status = 0 THEN oi.id END) * 100.0
             / NULLIF(h.capacity, 0), 1) AS occupancy_rate
FROM session s
JOIN movie m ON s.movie_id = m.id
JOIN hall  h ON s.hall_id  = h.id
LEFT JOIN orders o ON o.session_id = s.id
LEFT JOIN order_item oi ON oi.order_id = o.id
GROUP BY s.id, m.title, h.name, h.capacity, s.show_time, s.price;

-- 4. 每日票房视图：按支付日期统计订单数与销售额
CREATE OR REPLACE VIEW v_daily_sales AS
SELECT stat_date AS sale_date,
       SUM(order_count) AS order_count,
       SUM(box_office) AS amount
FROM movie_daily_sales_summary
GROUP BY stat_date;
