package com.cinema.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.cinema.common.BusinessException;
import com.cinema.entity.Hall;
import com.cinema.entity.Cinema;
import com.cinema.entity.Movie;
import com.cinema.entity.Seat;
import com.cinema.entity.Session;
import com.cinema.mapper.HallMapper;
import com.cinema.mapper.CinemaMapper;
import com.cinema.mapper.MovieMapper;
import com.cinema.mapper.OrderMapper;
import com.cinema.mapper.SeatMapper;
import com.cinema.mapper.SessionMapper;
import org.springframework.stereotype.Service;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.time.LocalDateTime;

@Service
public class SessionService {

    private final SessionMapper sessionMapper;
    private final SeatMapper seatMapper;
    private final OrderMapper orderMapper;
    private final MovieMapper movieMapper;
    private final HallMapper hallMapper;
    private final CinemaMapper cinemaMapper;

    public SessionService(SessionMapper sessionMapper, SeatMapper seatMapper,
                          OrderMapper orderMapper, MovieMapper movieMapper, HallMapper hallMapper,
                          CinemaMapper cinemaMapper) {
        this.sessionMapper = sessionMapper;
        this.seatMapper = seatMapper;
        this.orderMapper = orderMapper;
        this.movieMapper = movieMapper;
        this.hallMapper = hallMapper;
        this.cinemaMapper = cinemaMapper;
    }

    public List<Map<String, Object>> listByMovie(Long movieId) {
        return sessionMapper.listByMovie(movieId, LocalDateTime.now());
    }

    public List<Map<String, Object>> listCinemasByMovie(Long movieId, String city) {
        return sessionMapper.listCinemasByMovie(movieId, city, LocalDateTime.now());
    }

    public List<String> listCities() {
        return cinemaMapper.listCities();
    }

    public List<Map<String, Object>> listByMovieAndCinema(Long movieId, Long cinemaId) {
        return sessionMapper.listByMovieAndCinema(movieId, cinemaId, LocalDateTime.now());
    }

    public Map<String, Object> seats(Long sessionId) {
        Session s = sessionMapper.selectById(sessionId);
        if (s == null) throw new BusinessException("场次不存在");
        if (s.getStatus() == null || s.getStatus() == 0) throw new BusinessException("该场次已停售");
        if (s.getShowTime() == null || !s.getShowTime().isAfter(LocalDateTime.now())) {
            throw new BusinessException("该场次已开场，不能继续选座购票");
        }

        Movie m = movieMapper.selectById(s.getMovieId());
        validateMovieSchedule(m, s.getShowTime());
        Hall h = hallMapper.selectById(s.getHallId());
        Cinema c = h == null ? null : cinemaMapper.selectById(h.getCinemaId());
        int sold = orderMapper.countSoldSeats(sessionId);
        List<Long> soldSeatIds = orderMapper.listSoldSeatIds(sessionId);
        // 用实体返回，字段自动转驼峰，前端才能正确渲染
        List<Seat> seats = seatMapper.selectList(
                new QueryWrapper<Seat>().eq("hall_id", s.getHallId()).orderByAsc("row_no", "col_no"));

        Map<String, Object> sessionInfo = new HashMap<>();
        sessionInfo.put("id", s.getId());
        sessionInfo.put("movieId", s.getMovieId());
        sessionInfo.put("hallId", s.getHallId());
        sessionInfo.put("showTime", s.getShowTime());
        sessionInfo.put("price", s.getPrice());
        sessionInfo.put("status", s.getStatus());
        sessionInfo.put("movieTitle", m != null ? m.getTitle() : "");
        sessionInfo.put("hallName", h != null ? h.getName() : "");
        sessionInfo.put("cinemaName", c != null ? c.getName() : "");

        Map<String, Object> result = new HashMap<>();
        result.put("session", sessionInfo);
        result.put("soldCount", sold);
        result.put("soldSeatIds", soldSeatIds);
        result.put("seats", seats);
        return result;
    }

    public void create(Session s) {
        if (s.getMovieId() == null || s.getHallId() == null || s.getShowTime() == null) {
            throw new BusinessException("请完整填写排片信息");
        }
        Movie movie = movieMapper.selectById(s.getMovieId());
        validateMovieSchedule(movie, s.getShowTime());
        if (s.getStatus() == null) s.setStatus(1);
        sessionMapper.insert(s);
    }

    private void validateMovieSchedule(Movie movie, LocalDateTime showTime) {
        if (movie == null) throw new BusinessException("影片不存在");
        if (movie.getStatus() == null || movie.getStatus() == 0) {
            throw new BusinessException("影片已下架，不能排片或购票");
        }
        if (movie.getReleaseDate() == null || movie.getOfflineDate() == null) {
            throw new BusinessException("影片档期不完整，请先设置上映和下架日期");
        }
        java.time.LocalDate showDate = showTime.toLocalDate();
        if (showDate.isBefore(movie.getReleaseDate()) ||
                showDate.isAfter(movie.getOfflineDate())) {
            throw new BusinessException("排片日期必须在 " + movie.getReleaseDate() +
                    " 至 " + movie.getOfflineDate() + " 之间");
        }
    }
}
