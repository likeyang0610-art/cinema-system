package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.Review;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.math.BigDecimal;
import java.util.List;
import java.util.Map;

public interface ReviewMapper extends BaseMapper<Review> {

    @Select("SELECT COUNT(*) FROM review WHERE movie_id = #{movieId}")
    long countByMovie(Long movieId);

    @Select("<script>SELECT COUNT(*) FROM review WHERE user_id = #{userId}" +
            "<if test='from != null'> AND create_time &gt;= #{from}</if>" +
            "<if test='to != null'> AND create_time &lt; #{to}</if></script>")
    long countByUser(@Param("userId") Long userId,
                     @Param("from") java.time.LocalDateTime from,
                     @Param("to") java.time.LocalDateTime to);

    @Select("SELECT r.id, r.user_id AS userId, r.movie_id AS movieId, r.rating, r.content, r.create_time AS createTime, " +
            "u.username AS username, u.real_name AS realName " +
            "FROM review r JOIN `user` u ON r.user_id = u.id " +
            "WHERE r.movie_id = #{movieId} ORDER BY r.create_time DESC " +
            "LIMIT #{offset}, #{size}")
    List<Map<String, Object>> listByMoviePage(@Param("movieId") Long movieId,
                                              @Param("offset") int offset,
                                              @Param("size") int size);

    @Select("SELECT ROUND(AVG(rating), 1) FROM review WHERE movie_id = #{movieId}")
    BigDecimal avgRatingByMovie(Long movieId);
}
