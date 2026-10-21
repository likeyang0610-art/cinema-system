package com.cinema.service;

import com.cinema.mapper.MovieDailySalesSummaryMapper;
import com.cinema.mapper.OrderMapper;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.List;
import java.util.Map;

@Service
public class StatsService {

    private final OrderMapper orderMapper;
    private final com.cinema.mapper.MovieMapper movieMapper;
    private final MovieDailySalesSummaryMapper movieDailySalesSummaryMapper;

    public StatsService(OrderMapper orderMapper, com.cinema.mapper.MovieMapper movieMapper,
                        MovieDailySalesSummaryMapper movieDailySalesSummaryMapper) {
        this.orderMapper = orderMapper;
        this.movieMapper = movieMapper;
        this.movieDailySalesSummaryMapper = movieDailySalesSummaryMapper;
    }

    public List<Map<String, Object>> boxOffice(String from, String to, String dimension, Long movieId) {
        if ("movie".equalsIgnoreCase(dimension) && movieId != null) {
            return orderMapper.boxOfficeByDate(from, to, movieId);
        }
        if (from == null && to == null) {
            return orderMapper.boxOfficeFromView();
        }
        return movieDailySalesSummaryMapper.statByTimeRange(startOf(from), endOf(to));
    }

    public List<Map<String, Object>> movieRank(String from, String to, String dimension, Long movieId) {
        if ("movie".equalsIgnoreCase(dimension) && movieId != null) {
            return orderMapper.movieRankByDate(from, to, movieId);
        }
        if (from == null && to == null) {
            return orderMapper.movieRankFromView();
        }
        return orderMapper.movieRank(from, to);
    }

    public List<Map<String, Object>> occupancy(String from, String to, Long movieId) {
        List<Map<String, Object>> list = movieId == null
                ? orderMapper.occupancyByMovie(from, to)
                : orderMapper.occupancyByDate(from, to, movieId);
        for (Map<String, Object> m : list) {
            int capacity = ((Number) m.get("capacity")).intValue();
            long sold = m.get("sold") == null ? 0 : ((Number) m.get("sold")).longValue();
            m.put("occupancyRate", capacity == 0 ? 0 : Math.round(sold * 1000.0 / capacity) / 10.0);
        }
        return list;
    }

    public List<Map<String, Object>> hourly(String from, String to, Long movieId) {
        return orderMapper.hourlyStats(from, to, movieId);
    }

    public Map<String, Object> audience(Long movieId) {
        Map<String, Object> result = new java.util.HashMap<>();
        result.put("age", orderMapper.audienceAge(movieId));
        result.put("gender", orderMapper.audienceGender(movieId));
        return result;
    }

    public List<Map<String, Object>> heat(String from, String to, Long movieId) {
        return movieMapper.heatStats(from, to, movieId);
    }

    public Map<String, Object> todaySummary() {
        return orderMapper.todaySummary();
    }

    private LocalDateTime startOf(String value) {
        return value == null || value.isBlank()
                ? LocalDate.of(1970, 1, 1).atStartOfDay()
                : LocalDate.parse(value).atStartOfDay();
    }

    private LocalDateTime endOf(String value) {
        return value == null || value.isBlank()
                ? LocalDateTime.now()
                : LocalDate.parse(value).atTime(LocalTime.MAX);
    }
}
