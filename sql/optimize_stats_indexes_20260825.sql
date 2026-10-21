USE DB;

-- 统计分析按支付时间、下单时间和放映时间筛选时使用。
ALTER TABLE orders
  ADD INDEX idx_orders_status_pay_time_session (status, pay_time, session_id),
  ADD INDEX idx_orders_status_create_time_session (status, create_time, session_id);

ALTER TABLE session
  ADD INDEX idx_session_status_time_movie (status, show_time, movie_id, hall_id);
