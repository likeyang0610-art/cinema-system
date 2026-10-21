package com.cinema.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.cinema.common.BusinessException;
import com.cinema.dto.MovieSaveRequest;
import com.cinema.dto.MovieVO;
import com.cinema.entity.Movie;
import com.cinema.mapper.MovieMapper;
import com.cinema.mapper.ReviewMapper;
import com.cinema.mapper.SessionMapper;
import org.springframework.beans.BeanUtils;
import org.springframework.stereotype.Service;
import org.springframework.scheduling.annotation.Scheduled;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class MovieService {

    private final MovieMapper movieMapper;
    private final SessionMapper sessionMapper;
    private final ReviewMapper reviewMapper;

    public MovieService(MovieMapper movieMapper, SessionMapper sessionMapper, ReviewMapper reviewMapper) {
        this.movieMapper = movieMapper;
        this.sessionMapper = sessionMapper;
        this.reviewMapper = reviewMapper;
    }

    /**
     * 每分钟同步一次影片档期状态：待映 -> 热映 -> 下映。
     * 首次在服务启动 2 秒后执行，因此服务重启也会立即补齐错过的日期切换。
     */
    @Scheduled(initialDelay = 2000, fixedDelay = 60000)
    public void syncMovieScheduleStatus() {
        movieMapper.publishDueMovies();
        movieMapper.offlineExpiredMovies();
    }

    public List<MovieVO> list(String keyword, Integer status) {
        QueryWrapper<Movie> qw = new QueryWrapper<>();
        if (status != null) {
            qw.eq("status", status);
            LocalDate today = LocalDate.now();
            if (status == 1) {
                qw.le("release_date", today).ge("offline_date", today);
            } else if (status == 2) {
                qw.gt("release_date", today);
            }
        }
        if (keyword != null && !keyword.isBlank()) {
            String kw = keyword.trim();
            qw.and(w -> w.like("title", kw).or().like("genre", kw));
        }
        qw.orderByDesc("release_date");
        List<Movie> movies = movieMapper.selectList(qw);

        Map<Long, BigDecimal> ratingMap = new HashMap<>();
        for (Map<String, Object> r : movieMapper.avgRatings()) {
            Long movieId = ((Number) r.get("movieId")).longValue();
            ratingMap.put(movieId, new BigDecimal(r.get("avgRating").toString()));
        }

        List<MovieVO> vos = new ArrayList<>();
        for (Movie m : movies) {
            MovieVO vo = new MovieVO();
            BeanUtils.copyProperties(m, vo);
            vo.setAvgRating(ratingMap.getOrDefault(m.getId(), BigDecimal.ZERO));
            vos.add(vo);
        }
        return vos;
    }

    public Movie detail(Long id) {
        Movie m = movieMapper.selectById(id);
        if (m == null) throw new BusinessException("影片不存在");
        return m;
    }

    public List<Movie> adminList() {
        return movieMapper.selectList(new QueryWrapper<Movie>()
                .last("ORDER BY FIELD(status, 1, 2, 0), release_date DESC, id ASC"));
    }

    public Map<String, Object> adminPage(int page, int size) {
        int safePage = Math.max(page, 1);
        int safeSize = Math.min(Math.max(size, 1), 100);
        long total = movieMapper.selectCount(null);
        List<Movie> rows = movieMapper.selectList(new QueryWrapper<Movie>()
                .last("ORDER BY FIELD(status, 1, 2, 0), release_date DESC, id ASC LIMIT "
                        + ((safePage - 1) * safeSize) + "," + safeSize));
        Map<String, Object> result = new HashMap<>();
        result.put("list", rows);
        result.put("total", total);
        result.put("page", safePage);
        result.put("size", safeSize);
        return result;
    }

    public void save(MovieSaveRequest req) {
        if (req.getTitle() == null || req.getTitle().isBlank()) {
            throw new BusinessException("请填写片名");
        }
        if (req.getGenre() == null || req.getGenre().isBlank()) {
            throw new BusinessException("请至少选择一个影片分类，例如动作、恐怖或喜剧");
        }
        req.setGenre(java.util.Arrays.stream(req.getGenre().split("[/,，、]+"))
                .map(String::trim).filter(s -> !s.isBlank()).distinct()
                .collect(java.util.stream.Collectors.joining("/")));
        if (req.getLanguage() == null || req.getLanguage().isBlank()) req.setLanguage("中文");
        if (!java.util.Set.of("中文", "其他").contains(req.getLanguage().trim())) {
            throw new BusinessException("语言只能选择中文或其他");
        }
        req.setLanguage(req.getLanguage().trim());
        if (req.getReleaseDate() == null || req.getReleaseDate().isBlank()) {
            throw new BusinessException("请选择上映日期");
        }
        if (req.getOfflineDate() == null || req.getOfflineDate().isBlank()) {
            throw new BusinessException("请选择下架日期");
        }
        LocalDate releaseDate;
        LocalDate offlineDate;
        try {
            releaseDate = LocalDate.parse(req.getReleaseDate());
            offlineDate = LocalDate.parse(req.getOfflineDate());
        } catch (java.time.format.DateTimeParseException e) {
            throw new BusinessException("上映日期或下架日期格式不正确");
        }
        if (offlineDate.isBefore(releaseDate)) {
            throw new BusinessException("下架日期不能早于上映日期");
        }
        long showingDays = java.time.temporal.ChronoUnit.DAYS.between(releaseDate, offlineDate) + 1;
        if (showingDays < 25 || showingDays > 40) {
            throw new BusinessException("影片上映周期必须为 25–40 天（上映日和下架日均计入）");
        }
        Movie m = new Movie();
        BeanUtils.copyProperties(req, m);
        m.setReleaseDate(releaseDate);
        m.setOfflineDate(offlineDate);
        if (m.getId() == null) {
            if (m.getStatus() == null) m.setStatus(1);
            movieMapper.insert(m);
        } else {
            movieMapper.updateById(m);
        }
    }

    public void delete(Long id) {
        Movie movie = movieMapper.selectById(id);
        if (movie == null) throw new BusinessException("影片不存在");
        long sessionCount = sessionMapper.selectCount(new QueryWrapper<com.cinema.entity.Session>().eq("movie_id", id));
        long reviewCount = reviewMapper.countByMovie(id);
        if (sessionCount > 0 || reviewCount > 0) {
            movie.setStatus(0);
            movieMapper.updateById(movie);
            return;
        }
        movieMapper.deleteById(id);
    }
}
