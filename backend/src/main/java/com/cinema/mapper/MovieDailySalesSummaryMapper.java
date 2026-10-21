package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.MovieDailySalesSummary;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

public interface MovieDailySalesSummaryMapper extends BaseMapper<MovieDailySalesSummary> {

    @Insert("INSERT INTO movie_daily_sales_summary(" +
            "stat_date, movie_id, order_count, ticket_count, presale_ticket_count, regular_ticket_count, " +
            "box_office, presale_box_office, regular_box_office, refund_count, refund_amount) " +
            "VALUES(#{statDate}, #{movieId}, 1, #{ticketCount}, #{presaleTicketCount}, #{regularTicketCount}, " +
            "#{boxOffice}, #{presaleBoxOffice}, #{regularBoxOffice}, 0, 0) " +
            "ON DUPLICATE KEY UPDATE " +
            "order_count = order_count + 1, " +
            "ticket_count = ticket_count + VALUES(ticket_count), " +
            "presale_ticket_count = presale_ticket_count + VALUES(presale_ticket_count), " +
            "regular_ticket_count = regular_ticket_count + VALUES(regular_ticket_count), " +
            "box_office = box_office + VALUES(box_office), " +
            "presale_box_office = presale_box_office + VALUES(presale_box_office), " +
            "regular_box_office = regular_box_office + VALUES(regular_box_office)")
    int incrementPaid(@Param("statDate") LocalDate statDate,
                      @Param("movieId") Long movieId,
                      @Param("ticketCount") long ticketCount,
                      @Param("presaleTicketCount") long presaleTicketCount,
                      @Param("regularTicketCount") long regularTicketCount,
                      @Param("boxOffice") java.math.BigDecimal boxOffice,
                      @Param("presaleBoxOffice") java.math.BigDecimal presaleBoxOffice,
                      @Param("regularBoxOffice") java.math.BigDecimal regularBoxOffice);

    @Insert("INSERT INTO movie_daily_sales_summary(" +
            "stat_date, movie_id, order_count, ticket_count, presale_ticket_count, regular_ticket_count, " +
            "box_office, presale_box_office, regular_box_office, refund_count, refund_amount) " +
            "VALUES(#{statDate}, #{movieId}, #{orderCountDelta}, #{ticketDelta}, 0, #{regularTicketDelta}, " +
            "#{boxOfficeDelta}, 0, #{regularBoxOfficeDelta}, 1, #{refundAmount}) " +
            "ON DUPLICATE KEY UPDATE " +
            "order_count = order_count + VALUES(order_count), " +
            "ticket_count = ticket_count + VALUES(ticket_count), " +
            "regular_ticket_count = regular_ticket_count + VALUES(regular_ticket_count), " +
            "box_office = box_office + VALUES(box_office), " +
            "regular_box_office = regular_box_office + VALUES(regular_box_office), " +
            "refund_count = refund_count + 1, " +
            "refund_amount = refund_amount + VALUES(refund_amount)")
    int applyRefund(@Param("statDate") LocalDate statDate,
                    @Param("movieId") Long movieId,
                    @Param("orderCountDelta") long orderCountDelta,
                    @Param("ticketDelta") long ticketDelta,
                    @Param("regularTicketDelta") long regularTicketDelta,
                    @Param("boxOfficeDelta") java.math.BigDecimal boxOfficeDelta,
                    @Param("regularBoxOfficeDelta") java.math.BigDecimal regularBoxOfficeDelta,
                    @Param("refundAmount") java.math.BigDecimal refundAmount);

    @Delete("DELETE FROM movie_daily_sales_summary")
    int deleteAll();

    @Insert("INSERT INTO movie_daily_sales_summary(" +
            "stat_date, movie_id, order_count, ticket_count, presale_ticket_count, regular_ticket_count, " +
            "box_office, presale_box_office, regular_box_office, refund_count, refund_amount) " +
            "SELECT DATE(o.pay_time), s.movie_id, COUNT(DISTINCT o.id), COUNT(oi.id), 0, COUNT(oi.id), " +
            "COALESCE(SUM(oi.price), 0), 0, COALESCE(SUM(oi.price), 0), 0, 0 " +
            "FROM orders o JOIN session s ON s.id = o.session_id " +
            "JOIN order_item oi ON oi.order_id = o.id AND oi.status = 0 " +
            "WHERE o.status = 1 AND o.pay_time IS NOT NULL " +
            "GROUP BY DATE(o.pay_time), s.movie_id")
    int rebuildPaid();

    @Insert("INSERT INTO movie_daily_sales_summary(stat_date, movie_id, refund_count, refund_amount) " +
            "SELECT DATE(o.pay_time), s.movie_id, COUNT(*), COALESCE(SUM(o.total_price), 0) " +
            "FROM orders o JOIN session s ON s.id = o.session_id " +
            "WHERE o.status = 3 AND o.pay_time IS NOT NULL " +
            "GROUP BY DATE(o.pay_time), s.movie_id " +
            "ON DUPLICATE KEY UPDATE refund_count = VALUES(refund_count), refund_amount = VALUES(refund_amount)")
    int rebuildRefunds();

    @Select("SELECT m.id AS movieId, m.title AS movieTitle, " +
            "COALESCE(SUM(d.order_count), 0) AS orderCount, " +
            "COALESCE(SUM(d.ticket_count), 0) AS ticketCount, " +
            "COALESCE(SUM(d.presale_box_office), 0) AS presaleBoxOffice, " +
            "COALESCE(SUM(d.regular_box_office), 0) AS regularBoxOffice, " +
            "COALESCE(SUM(d.box_office), 0) AS boxOffice " +
            "FROM movie_daily_sales_summary d JOIN movie m ON m.id = d.movie_id " +
            "WHERE d.stat_date BETWEEN DATE(#{startTime}) AND DATE(#{endTime}) " +
            "GROUP BY m.id, m.title ORDER BY boxOffice DESC")
    List<Map<String, Object>> statByTimeRange(@Param("startTime") LocalDateTime startTime,
                                              @Param("endTime") LocalDateTime endTime);
}
