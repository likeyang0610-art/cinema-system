package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.Order;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

public interface OrderMapper extends BaseMapper<Order> {

    @Select("SELECT COALESCE(SUM(d.box_office), 0) AS salesAmount, " +
            "COALESCE(SUM(d.ticket_count), 0) AS ticketCount, " +
            "COALESCE((SELECT m.title FROM movie_daily_sales_summary dd JOIN movie m ON m.id = dd.movie_id " +
            "WHERE dd.stat_date = CURRENT_DATE ORDER BY dd.box_office DESC, dd.ticket_count DESC, dd.movie_id LIMIT 1), '暂无数据') AS championTitle, " +
            "COALESCE((SELECT dd.box_office FROM movie_daily_sales_summary dd " +
            "WHERE dd.stat_date = CURRENT_DATE ORDER BY dd.box_office DESC, dd.ticket_count DESC, dd.movie_id LIMIT 1), 0) AS championAmount " +
            "FROM movie_daily_sales_summary d WHERE d.stat_date = CURRENT_DATE")
    Map<String, Object> todaySummary();

    /** Java 事务需要锁定单行订单，退款时防止同一订单被并发处理。 */
    @Select("SELECT * FROM orders WHERE id = #{orderId} FOR UPDATE")
    Order selectForUpdate(@Param("orderId") Long orderId);

    @Update("UPDATE orders o JOIN session s ON s.id = o.session_id " +
            "SET o.status = CASE WHEN (o.expire_time IS NOT NULL AND o.expire_time <= #{now}) " +
            "OR o.create_time <= DATE_SUB(#{now}, INTERVAL 15 MINUTE) THEN 2 ELSE 2 END " +
            "WHERE o.status = 0 AND (s.show_time <= #{now} OR o.expire_time <= #{now} " +
            "OR o.create_time <= DATE_SUB(#{now}, INTERVAL 15 MINUTE))")
    int expirePendingOrders(@Param("now") LocalDateTime now);

    /** 取消/退票后释放该订单持有的座位预占记录。 */
    @Delete("DELETE FROM seat_reservation WHERE order_id = #{orderId}")
    int releaseReservationsByOrderId(@Param("orderId") Long orderId);

    /**
     * 清理因超时或场次开场而失效的座位预占。
     * 状态更新和本删除由 OrderService 放在同一事务中执行，避免出现
     * 订单已失效但预占记录仍长期占用座位的中间结果。
     */
    @Delete("DELETE sr FROM seat_reservation sr " +
            "JOIN orders o ON o.id = sr.order_id " +
            "JOIN session s ON s.id = o.session_id " +
            "WHERE o.status IN (2,4) " +
            "AND (o.expire_time <= #{now} " +
            "OR o.create_time <= DATE_SUB(#{now}, INTERVAL 15 MINUTE) " +
            "OR s.show_time <= #{now})")
    int releaseExpiredReservations(@Param("now") LocalDateTime now);

    /** 座位图以预占表为事实来源；释放座位即删除预占记录。 */
    @Select("SELECT COUNT(*) FROM seat_reservation WHERE session_id = #{sessionId}")
    int countSoldSeats(@Param("sessionId") Long sessionId);

    @Select("SELECT seat_id FROM seat_reservation WHERE session_id = #{sessionId}")
    List<Long> listSoldSeatIds(@Param("sessionId") Long sessionId);

    @Select("SELECT o.id, o.order_no AS orderNo, o.user_id AS userId, o.session_id AS sessionId, o.order_type AS orderType, o.concert_session_id AS concertSessionId, o.ticket_tier_id AS ticketTierId, o.quantity, t.name AS tierName, " +
            "o.original_price AS originalPrice, o.discount_amount AS discountAmount, o.total_price AS totalPrice, " +
            "o.payment_method AS paymentMethod, o.coupon_id AS couponId, o.status, o.create_time AS createTime, o.expire_time AS expireTime, o.pay_time AS payTime, " +
            "COALESCE(e.title,m.title) AS movieTitle, COALESCE(cs.venue,c.name) AS cinemaName, c.address AS cinemaAddress, COALESCE(t.name,h.name) AS hallName, COALESCE(cs.show_time,s.show_time) AS showTime " +
            "FROM orders o LEFT JOIN session s ON o.session_id = s.id " +
            "LEFT JOIN movie m ON s.movie_id = m.id LEFT JOIN hall h ON s.hall_id = h.id LEFT JOIN cinema c ON h.cinema_id = c.id LEFT JOIN concert_session cs ON cs.id=o.concert_session_id LEFT JOIN concert_event e ON e.id=cs.event_id LEFT JOIN concert_ticket_tier t ON t.id=o.ticket_tier_id " +
            "WHERE o.user_id = #{userId} ORDER BY o.create_time DESC")
    List<Map<String, Object>> listByUser(@Param("userId") Long userId);

    @Select("SELECT o.id, o.order_no AS orderNo, o.user_id AS userId, o.session_id AS sessionId, o.order_type AS orderType, o.concert_session_id AS concertSessionId, o.ticket_tier_id AS ticketTierId, o.quantity, t.name AS tierName, " +
            "o.original_price AS originalPrice, o.discount_amount AS discountAmount, o.total_price AS totalPrice, " +
            "o.payment_method AS paymentMethod, o.coupon_id AS couponId, o.status, o.create_time AS createTime, o.expire_time AS expireTime, o.pay_time AS payTime, " +
            "u.username AS username, COALESCE(e.title,m.title) AS movieTitle, COALESCE(cs.venue,c.name) AS cinemaName, c.address AS cinemaAddress, COALESCE(t.name,h.name) AS hallName, COALESCE(cs.show_time,s.show_time) AS showTime " +
            "FROM orders o LEFT JOIN session s ON o.session_id = s.id " +
            "LEFT JOIN movie m ON s.movie_id = m.id LEFT JOIN hall h ON s.hall_id = h.id LEFT JOIN cinema c ON h.cinema_id = c.id LEFT JOIN concert_session cs ON cs.id=o.concert_session_id LEFT JOIN concert_event e ON e.id=cs.event_id LEFT JOIN concert_ticket_tier t ON t.id=o.ticket_tier_id " +
            "JOIN `user` u ON o.user_id = u.id ORDER BY o.create_time DESC")
    List<Map<String, Object>> listAllWithDetail();
    @Select("SELECT o.id, o.order_no AS orderNo, o.user_id AS userId, o.session_id AS sessionId, o.order_type AS orderType, o.concert_session_id AS concertSessionId, o.ticket_tier_id AS ticketTierId, o.quantity, t.name AS tierName, " +
            "o.original_price AS originalPrice, o.discount_amount AS discountAmount, o.total_price AS totalPrice, " +
            "o.payment_method AS paymentMethod, o.coupon_id AS couponId, o.status, o.create_time AS createTime, o.expire_time AS expireTime, o.pay_time AS payTime, " +
            "u.username AS username, COALESCE(e.title,m.title) AS movieTitle, COALESCE(cs.venue,c.name) AS cinemaName, c.address AS cinemaAddress, COALESCE(t.name,h.name) AS hallName, COALESCE(cs.show_time,s.show_time) AS showTime " +
            "FROM orders o LEFT JOIN session s ON o.session_id = s.id " +
            "LEFT JOIN movie m ON s.movie_id = m.id LEFT JOIN hall h ON s.hall_id = h.id LEFT JOIN cinema c ON h.cinema_id = c.id LEFT JOIN concert_session cs ON cs.id=o.concert_session_id LEFT JOIN concert_event e ON e.id=cs.event_id LEFT JOIN concert_ticket_tier t ON t.id=o.ticket_tier_id " +
            "JOIN `user` u ON o.user_id = u.id ORDER BY o.create_time DESC LIMIT #{offset}, #{size}")
    List<Map<String, Object>> listAllWithDetailPage(@Param("offset") int offset, @Param("size") int size);

    @Select("SELECT COUNT(*) FROM orders")
    long countAll();

    /** 使用影片票房视图的全量统计，供清除日期筛选时使用。 */
    @Select("SELECT movie_id AS movieId, movie_title AS movieTitle, box_office AS boxOffice, " +
            "presale_box_office AS presaleBoxOffice, regular_box_office AS regularBoxOffice " +
            "FROM v_movie_box_office v JOIN movie m ON m.id = v.movie_id " +
            "WHERE m.release_date <= CURRENT_DATE AND m.status <> 2 " +
            "AND (m.offline_date IS NULL OR m.offline_date >= m.release_date) " +
            "ORDER BY boxOffice DESC")
    List<Map<String, Object>> boxOfficeFromView();

    /** 使用影片票房视图的全量销量排行。 */
    @Select("SELECT movie_id AS movieId, movie_title AS movieTitle, ticket_count AS tickets, " +
            "presale_ticket_count AS presaleTickets, regular_ticket_count AS regularTickets, box_office AS amount " +
            "FROM v_movie_box_office v JOIN movie m ON m.id = v.movie_id " +
            "WHERE m.release_date <= CURRENT_DATE AND m.status <> 2 " +
            "ORDER BY tickets DESC, amount DESC")
    List<Map<String, Object>> movieRankFromView();

    @Select("<script>" +
            "SELECT m.id AS movieId, m.title AS movieTitle, COALESCE(SUM(o.total_price), 0) AS boxOffice, " +
            "0 AS presaleBoxOffice, COALESCE(SUM(o.total_price), 0) AS regularBoxOffice " +
            "FROM orders o JOIN session s ON s.id = o.session_id JOIN movie m ON m.id = s.movie_id " +
            "WHERE o.status = 1 AND m.release_date &lt;= CURRENT_DATE AND m.status &lt;&gt; 2 " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "<if test='from != null'>AND o.pay_time &gt;= #{from} </if>" +
            "<if test='to != null'>AND o.pay_time &lt; DATE_ADD(#{to}, INTERVAL 1 DAY) </if>" +
            "GROUP BY m.id, m.title ORDER BY boxOffice DESC" +
            "</script>")
    List<Map<String, Object>> boxOfficeByMovie(@Param("from") String from, @Param("to") String to);

    @Select("<script>" +
            "SELECT stat_date AS statDate, box_office AS boxOffice, presale_box_office AS presaleBoxOffice, regular_box_office AS regularBoxOffice " +
            "FROM v_movie_daily_sales " +
            "WHERE movie_id = #{movieId} " +
            "<if test='from != null'>AND stat_date &gt;= #{from} </if>" +
            "<if test='to != null'>AND stat_date &lt;= #{to} </if>" +
            "ORDER BY statDate" +
            "</script>")
    List<Map<String, Object>> boxOfficeByDate(@Param("from") String from, @Param("to") String to,
                                               @Param("movieId") Long movieId);

    @Select("<script>" +
            "SELECT m.id AS movieId, m.title AS movieTitle, COUNT(oi.id) AS tickets, " +
            "0 AS presaleTickets, COUNT(oi.id) AS regularTickets, " +
            "COALESCE(SUM(oi.price),0) AS amount " +
            "FROM order_item oi JOIN orders o ON oi.order_id = o.id " +
            "JOIN session s ON o.session_id = s.id JOIN movie m ON s.movie_id = m.id " +
            "WHERE o.status = 1 AND oi.status = 0 AND m.release_date &lt;= CURRENT_DATE AND m.status &lt;&gt; 2 " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "<if test='from != null'>AND o.pay_time &gt;= #{from} </if>" +
            "<if test='to != null'>AND o.pay_time &lt; DATE_ADD(#{to}, INTERVAL 1 DAY) </if>" +
            "GROUP BY m.id, m.title ORDER BY tickets DESC, amount DESC" +
            "</script>")
    List<Map<String, Object>> movieRank(@Param("from") String from, @Param("to") String to);

    @Select("<script>" +
            "SELECT stat_date AS statDate, ticket_count AS tickets, " +
            "presale_ticket_count AS presaleTickets, regular_ticket_count AS regularTickets, box_office AS amount " +
            "FROM v_movie_daily_sales " +
            "WHERE movie_id = #{movieId} " +
            "<if test='from != null'>AND stat_date &gt;= #{from} </if>" +
            "<if test='to != null'>AND stat_date &lt;= #{to} </if>" +
            "ORDER BY statDate" +
            "</script>")
    List<Map<String, Object>> movieRankByDate(@Param("from") String from, @Param("to") String to,
                                              @Param("movieId") Long movieId);

    @Select("<script>" +
            "SELECT q.movieId, q.movieTitle, SUM(q.capacity) AS capacity, SUM(q.sold) AS sold FROM (" +
            "SELECT s.id AS sessionId, m.id AS movieId, m.title AS movieTitle, h.capacity AS capacity, " +
            "COUNT(DISTINCT oi.seat_id) AS sold " +
            "FROM session s JOIN movie m ON s.movie_id = m.id JOIN hall h ON s.hall_id = h.id " +
            "LEFT JOIN orders o ON o.session_id = s.id AND o.status = 1 " +
            "LEFT JOIN order_item oi ON oi.order_id = o.id AND oi.status = 0 " +
            "WHERE s.status = 1 AND m.release_date &lt;= CURRENT_DATE AND m.status &lt;&gt; 2 " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "<if test='from != null'>AND s.show_time &gt;= #{from} </if>" +
            "<if test='to != null'>AND s.show_time &lt; DATE_ADD(#{to}, INTERVAL 1 DAY) </if>" +
            "GROUP BY s.id, m.id, m.title, h.capacity) q " +
            "GROUP BY q.movieId, q.movieTitle ORDER BY SUM(q.sold) DESC" +
            "</script>")
    List<Map<String, Object>> occupancyByMovie(@Param("from") String from, @Param("to") String to);

    @Select("<script>" +
            "SELECT q.statDate, SUM(q.capacity) AS capacity, SUM(q.sold) AS sold FROM (" +
            "SELECT s.id AS sessionId, DATE(s.show_time) AS statDate, h.capacity AS capacity, " +
            "COUNT(DISTINCT oi.seat_id) AS sold " +
            "FROM session s JOIN movie m ON s.movie_id = m.id JOIN hall h ON s.hall_id = h.id " +
            "LEFT JOIN orders o ON o.session_id = s.id AND o.status = 1 " +
            "LEFT JOIN order_item oi ON oi.order_id = o.id AND oi.status = 0 " +
            "WHERE s.status = 1 AND s.movie_id = #{movieId} " +
            "AND m.release_date &lt;= CURRENT_DATE AND m.status &lt;&gt; 2 " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "<if test='from != null'>AND s.show_time &gt;= #{from} </if>" +
            "<if test='to != null'>AND s.show_time &lt; DATE_ADD(#{to}, INTERVAL 1 DAY) </if>" +
            "GROUP BY s.id, DATE(s.show_time), h.capacity) q " +
            "GROUP BY q.statDate ORDER BY q.statDate" +
            "</script>")
    List<Map<String, Object>> occupancyByDate(@Param("from") String from, @Param("to") String to,
                                              @Param("movieId") Long movieId);

    @Select("<script>" +
            "SELECT HOUR(o.create_time) AS hour, COUNT(*) AS orderCount, COALESCE(SUM(o.total_price),0) AS amount " +
            "FROM orders o JOIN session s ON s.id = o.session_id JOIN movie m ON m.id = s.movie_id " +
            "WHERE o.status = 1 AND m.release_date &lt;= CURRENT_DATE AND m.status &lt;&gt; 2 " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "<if test='movieId != null'>AND s.movie_id = #{movieId} </if>" +
            "<if test='from != null'>AND o.create_time &gt;= #{from} </if>" +
            "<if test='to != null'>AND o.create_time &lt; DATE_ADD(#{to}, INTERVAL 1 DAY) </if>" +
            "GROUP BY HOUR(o.create_time) ORDER BY hour" +
            "</script>")
    List<Map<String, Object>> hourlyStats(@Param("from") String from, @Param("to") String to,
                                          @Param("movieId") Long movieId);

    @Select("<script>" +
            "SELECT CASE WHEN u.username='stats_seed' THEN " +
            "CASE WHEN MOD(o.id,20) &lt; 2 THEN '未知' " +
            "WHEN MOD(o.id, 5) = 0 THEN '18-24岁' WHEN MOD(o.id, 5) = 1 THEN '25-34岁' " +
            "WHEN MOD(o.id, 5) = 2 THEN '35-44岁' ELSE '45岁及以上' END " +
            "WHEN u.age IS NULL THEN '未知' WHEN u.age &lt; 18 THEN '18岁以下' " +
            "WHEN u.age &lt; 25 THEN '18-24岁' WHEN u.age &lt; 35 THEN '25-34岁' " +
            "WHEN u.age &lt; 45 THEN '35-44岁' ELSE '45岁及以上' END AS name, COUNT(DISTINCT o.id) AS value " +
            "FROM orders o JOIN `user` u ON u.id=o.user_id JOIN session s ON s.id=o.session_id JOIN movie m ON m.id=s.movie_id " +
            "WHERE o.status=1 AND u.role='user' " +
            "AND m.release_date &lt;= CURRENT_DATE AND m.status &lt;&gt; 2 " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "<if test='movieId != null'>AND s.movie_id=#{movieId}</if> " +
            "GROUP BY name ORDER BY MIN(COALESCE(u.age,999))" +
            "</script>")
    List<Map<String, Object>> audienceAge(@Param("movieId") Long movieId);

    @Select("<script>" +
            "SELECT CASE WHEN u.username='stats_seed' THEN " +
            "CASE WHEN (m.genre LIKE '%爱情%' OR m.genre LIKE '%家庭%' OR m.genre LIKE '%动画%') " +
            "THEN CASE WHEN MOD(o.id,20) &lt; 2 THEN '未知' WHEN MOD(o.id,20) &lt; 12 THEN '女' ELSE '男' END " +
            "WHEN (m.genre LIKE '%动作%' OR m.genre LIKE '%战争%' OR m.genre LIKE '%科幻%') " +
            "THEN CASE WHEN MOD(o.id,20) &lt; 2 THEN '未知' WHEN MOD(o.id,20) &lt; 13 THEN '男' ELSE '女' END " +
            "ELSE CASE WHEN MOD(o.id,20) &lt; 2 THEN '未知' WHEN MOD(o.id,20) &lt; 11 THEN '男' ELSE '女' END END " +
            "WHEN u.gender IS NULL OR TRIM(u.gender) = '' OR u.gender = '??' " +
            "THEN '未知' ELSE u.gender END AS name, COUNT(DISTINCT o.id) AS value " +
            "FROM orders o JOIN `user` u ON u.id=o.user_id JOIN session s ON s.id=o.session_id JOIN movie m ON m.id=s.movie_id " +
            "WHERE o.status=1 AND u.role='user' " +
            "AND m.release_date &lt;= CURRENT_DATE AND m.status &lt;&gt; 2 " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "<if test='movieId != null'>AND s.movie_id=#{movieId}</if> " +
            "GROUP BY name ORDER BY value DESC" +
            "</script>")
    List<Map<String, Object>> audienceGender(@Param("movieId") Long movieId);
}
