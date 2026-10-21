package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.Session;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;
import java.time.LocalDateTime;

public interface SessionMapper extends BaseMapper<Session> {

    @Select("SELECT s.id, s.movie_id AS movieId, s.hall_id AS hallId, s.show_time AS showTime, " +
            "s.price, s.status, m.title AS movieTitle, m.poster_url AS posterUrl, " +
            "h.name AS hallName, h.hall_type AS hallType, h.capacity AS capacity, " +
            "c.id AS cinemaId, c.city AS cinemaCity, c.name AS cinemaName, c.address AS cinemaAddress " +
            "FROM session s JOIN movie m ON s.movie_id = m.id JOIN hall h ON s.hall_id = h.id JOIN cinema c ON h.cinema_id = c.id " +
            "WHERE s.movie_id = #{movieId} AND s.status = 1 AND m.status = 1 AND s.show_time > #{now} " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date ORDER BY s.show_time")
    List<Map<String, Object>> listByMovie(@Param("movieId") Long movieId,
                                          @Param("now") LocalDateTime now);

    @Select("SELECT c.id, c.city, c.brand, c.district, c.name, c.address, c.phone, COUNT(s.id) AS sessionCount, MIN(s.price) AS minPrice " +
            "FROM session s JOIN movie m ON s.movie_id = m.id JOIN hall h ON s.hall_id = h.id JOIN cinema c ON h.cinema_id = c.id " +
            "WHERE s.movie_id = #{movieId} AND (#{city} IS NULL OR c.city = #{city}) AND s.status = 1 AND m.status = 1 AND s.show_time > #{now} " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "GROUP BY c.id, c.city, c.brand, c.district, c.name, c.address, c.phone ORDER BY minPrice, c.id")
    List<Map<String, Object>> listCinemasByMovie(@Param("movieId") Long movieId,
                                                  @Param("city") String city,
                                                  @Param("now") LocalDateTime now);

    @Select("SELECT s.id, s.movie_id AS movieId, s.hall_id AS hallId, s.show_time AS showTime, " +
            "s.price, s.status, m.title AS movieTitle, h.name AS hallName, h.hall_type AS hallType, h.capacity AS capacity, " +
            "c.id AS cinemaId, c.city AS cinemaCity, c.name AS cinemaName, c.address AS cinemaAddress " +
            "FROM session s JOIN movie m ON s.movie_id = m.id JOIN hall h ON s.hall_id = h.id JOIN cinema c ON h.cinema_id = c.id " +
            "WHERE s.movie_id = #{movieId} AND h.cinema_id = #{cinemaId} AND s.status = 1 AND m.status = 1 AND s.show_time > #{now} " +
            "AND DATE(s.show_time) BETWEEN m.release_date AND m.offline_date " +
            "ORDER BY s.show_time")
    List<Map<String, Object>> listByMovieAndCinema(@Param("movieId") Long movieId,
                                                    @Param("cinemaId") Long cinemaId,
                                                    @Param("now") LocalDateTime now);

    @Select("<script>" +
            "SELECT s.id, s.movie_id AS movieId, s.hall_id AS hallId, s.show_time AS showTime, " +
            "s.price, s.status, m.title AS movieTitle, c.name AS cinemaName, c.city AS cinemaCity, h.name AS hallName " +
            "FROM session s JOIN movie m ON s.movie_id = m.id JOIN hall h ON s.hall_id = h.id JOIN cinema c ON h.cinema_id = c.id " +
            "WHERE s.show_time >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) " +
            "AND s.show_time &lt; DATE_ADD(CURDATE(), INTERVAL 15 DAY) " +
            "<if test='movieId != null'>AND s.movie_id = #{movieId} </if>" +
            "<if test='cinemaId != null'>AND h.cinema_id = #{cinemaId} </if>" +
            "<if test='hallId != null'>AND s.hall_id = #{hallId} </if>" +
            "<if test='city != null and city != &quot;&quot;'>AND c.city = #{city} </if>" +
            "ORDER BY s.show_time DESC LIMIT #{offset}, #{size}" +
            "</script>")
    List<Map<String, Object>> listAdminPage(@Param("movieId") Long movieId,
                                            @Param("cinemaId") Long cinemaId,
                                            @Param("hallId") Long hallId,
                                            @Param("city") String city,
                                            @Param("offset") int offset,
                                            @Param("size") int size);

    @Select("<script>" +
            "SELECT COUNT(*) FROM session s JOIN hall h ON s.hall_id = h.id JOIN cinema c ON h.cinema_id = c.id " +
            "WHERE s.show_time >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) " +
            "AND s.show_time &lt; DATE_ADD(CURDATE(), INTERVAL 15 DAY) " +
            "<if test='movieId != null'>AND s.movie_id = #{movieId} </if>" +
            "<if test='cinemaId != null'>AND h.cinema_id = #{cinemaId} </if>" +
            "<if test='hallId != null'>AND s.hall_id = #{hallId} </if>" +
            "<if test='city != null and city != &quot;&quot;'>AND c.city = #{city} </if>" +
            "</script>")
    long countAdmin(@Param("movieId") Long movieId, @Param("cinemaId") Long cinemaId,
                    @Param("hallId") Long hallId, @Param("city") String city);
}
