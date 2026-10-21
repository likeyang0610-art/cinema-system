USE DB;
SET NAMES utf8mb4;

DROP PROCEDURE IF EXISTS sp_split_stats_orders_under_400;
DELIMITER $$
CREATE PROCEDURE sp_split_stats_orders_under_400()
BEGIN
    DECLARE done INT DEFAULT 0;
    DECLARE v_order_id BIGINT;
    DECLARE v_order_no VARCHAR(32);
    DECLARE v_user_id BIGINT;
    DECLARE v_session_id BIGINT;
    DECLARE v_discount DECIMAL(10,2);
    DECLARE v_payment_method VARCHAR(20);
    DECLARE v_status TINYINT;
    DECLARE v_create_time DATETIME;
    DECLARE v_pay_time DATETIME;
    DECLARE v_source VARCHAR(40);
    DECLARE v_unit_price DECIMAL(10,2);
    DECLARE v_chunk_size INT;
    DECLARE v_group_count INT;
    DECLARE v_group_no INT;
    DECLARE v_group_total DECIMAL(10,2);
    DECLARE v_first_total DECIMAL(10,2);
    DECLARE v_new_order_id BIGINT;

    DECLARE cur CURSOR FOR
        SELECT o.id, o.order_no, o.user_id, o.session_id, o.discount_amount,
               o.payment_method, o.status, o.create_time, o.pay_time, o.order_source
        FROM orders o
        JOIN `user` u ON u.id = o.user_id
        WHERE u.username = 'stats_seed' AND o.total_price > 400
        ORDER BY o.id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = 1;

    CREATE TEMPORARY TABLE IF NOT EXISTS tmp_split_items (
        item_id BIGINT PRIMARY KEY,
        group_no INT NOT NULL,
        price DECIMAL(10,2) NOT NULL
    ) ENGINE=InnoDB;

    START TRANSACTION;
    OPEN cur;
    order_loop: LOOP
        FETCH cur INTO v_order_id, v_order_no, v_user_id, v_session_id, v_discount,
            v_payment_method, v_status, v_create_time, v_pay_time, v_source;
        IF done = 1 THEN LEAVE order_loop; END IF;

        SELECT COALESCE(MIN(price), 1) INTO v_unit_price
        FROM order_item WHERE order_id = v_order_id;
        SET v_chunk_size = GREATEST(1, FLOOR(400 / GREATEST(v_unit_price, 0.01)));

        TRUNCATE TABLE tmp_split_items;
        INSERT INTO tmp_split_items(item_id, group_no, price)
        SELECT oi.id,
               FLOOR((ROW_NUMBER() OVER (ORDER BY oi.id) - 1) / v_chunk_size) + 1,
               oi.price
        FROM order_item oi WHERE oi.order_id = v_order_id;

        SELECT COALESCE(MAX(group_no), 1) INTO v_group_count FROM tmp_split_items;
        SELECT COALESCE(SUM(price), 0) INTO v_first_total
        FROM tmp_split_items WHERE group_no = 1;

        SET v_group_no = 2;
        WHILE v_group_no <= v_group_count DO
            SELECT SUM(price) INTO v_group_total
            FROM tmp_split_items WHERE group_no = v_group_no;

            INSERT INTO orders(
                order_no, user_id, session_id, original_price, discount_amount,
                total_price, payment_method, coupon_id, status, create_time,
                pay_time, order_source
            ) VALUES (
                CONCAT(v_order_no, '-', LPAD(v_group_no, 2, '0')),
                v_user_id, v_session_id, v_group_total, 0, v_group_total,
                v_payment_method, NULL, v_status, v_create_time, v_pay_time,
                CONCAT(COALESCE(v_source, 'stats_seed'), '_split')
            );
            SET v_new_order_id = LAST_INSERT_ID();

            UPDATE order_item oi
            JOIN tmp_split_items tsi ON tsi.item_id = oi.id
            SET oi.order_id = v_new_order_id
            WHERE oi.order_id = v_order_id AND tsi.group_no = v_group_no;

            SET v_group_no = v_group_no + 1;
        END WHILE;

        UPDATE orders
        SET original_price = v_first_total + COALESCE(v_discount, 0),
            total_price = v_first_total
        WHERE id = v_order_id;
    END LOOP;
    CLOSE cur;
    COMMIT;

    DROP TEMPORARY TABLE IF EXISTS tmp_split_items;
    CALL sp_rebuild_movie_daily_sales();
END$$
DELIMITER ;

CALL sp_split_stats_orders_under_400();
DROP PROCEDURE IF EXISTS sp_split_stats_orders_under_400;

SELECT COUNT(*) AS remaining_over_400
FROM orders o JOIN `user` u ON u.id = o.user_id
WHERE u.username = 'stats_seed' AND o.total_price > 400;
SELECT COUNT(*) AS order_count, ROUND(SUM(total_price), 2) AS total_amount,
       MAX(total_price) AS max_order_amount
FROM orders o JOIN `user` u ON u.id = o.user_id
WHERE u.username = 'stats_seed';
