package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.Movie;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Param;

import java.util.List;
import java.util.Map;

public interface MovieMapper extends BaseMapper<Movie> {

    @Select("SELECT * FROM movie WHERE status = 1 AND (title LIKE CONCAT('%', #{kw}, '%') OR genre LIKE CONCAT('%', #{kw}, '%')) ORDER BY release_date DESC")
    List<Movie> search(String kw);

    @Select("SELECT movie_id AS movieId, avg_rating AS avgRating FROM v_movie_rating WHERE review_count > 0")
    List<Map<String, Object>> avgRatings();

    @Select("<script>" +
            "SELECT mh.movie_id AS movieId, m.title AS movieTitle, m.genre, " +
            "mh.heat_date AS heatDate, mh.heat_score AS heatScore, mh.heat_label AS heatLabel " +
            "FROM movie_heat mh JOIN movie m ON m.id = mh.movie_id " +
            "WHERE mh.heat_date BETWEEN COALESCE(#{from}, '1000-01-01') AND COALESCE(#{to}, '9999-12-31') " +
            "<if test='movieId != null'>AND mh.movie_id = #{movieId}</if> " +
            "ORDER BY mh.heat_date, mh.heat_score DESC, mh.movie_id" +
            "</script>")
    List<Map<String, Object>> heatStats(@Param("from") String from,
                                        @Param("to") String to,
                                        @Param("movieId") Long movieId);

    @Update("UPDATE movie SET status = 1 WHERE status = 2 " +
            "AND release_date IS NOT NULL AND release_date <= CURDATE() " +
            "AND offline_date IS NOT NULL AND offline_date >= CURDATE()")
    int publishDueMovies();

    @Update("UPDATE movie SET status = 0 WHERE status IN (1, 2) " +
            "AND offline_date IS NOT NULL AND offline_date < CURDATE()")
    int offlineExpiredMovies();

    @Select("SELECT m.id, m.title, m.genre, m.language, m.duration, m.director, m.actors, " +
            "m.release_date AS releaseDate, m.offline_date AS offlineDate, m.base_price AS basePrice, " +
            "m.description, m.poster_url AS posterUrl, m.status, " +
            "COALESCE(r.avg_rating, 0) AS avgRating, f.create_time AS favoriteTime " +
            "FROM user_movie_favorite f JOIN movie m ON m.id = f.movie_id " +
            "LEFT JOIN v_movie_rating r ON r.movie_id = m.id " +
            "WHERE f.user_id = #{userId} ORDER BY f.create_time DESC")
    List<Map<String, Object>> listFavorites(@Param("userId") Long userId);

    @Insert("INSERT IGNORE INTO user_movie_favorite(user_id, movie_id, create_time) VALUES(#{userId}, #{movieId}, NOW())")
    int addFavorite(@Param("userId") Long userId, @Param("movieId") Long movieId);

    @Delete("DELETE FROM user_movie_favorite WHERE user_id = #{userId} AND movie_id = #{movieId}")
    int removeFavorite(@Param("userId") Long userId, @Param("movieId") Long movieId);
}
