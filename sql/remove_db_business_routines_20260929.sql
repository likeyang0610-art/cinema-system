USE DB;

DROP TRIGGER IF EXISTS trg_order_no_before_insert;
DROP TRIGGER IF EXISTS trg_order_pay_before_update;
DROP TRIGGER IF EXISTS trg_order_sales_summary_after_update;
DROP TRIGGER IF EXISTS trg_order_item_prevent_dup_seat;
DROP TRIGGER IF EXISTS trg_session_validate_before_insert;

DROP PROCEDURE IF EXISTS sp_create_cinema_order;
DROP PROCEDURE IF EXISTS sp_refund_order;
DROP PROCEDURE IF EXISTS sp_refund_order_items;
DROP PROCEDURE IF EXISTS sp_rebuild_movie_daily_sales;
DROP PROCEDURE IF EXISTS sp_stat_by_time_range;
