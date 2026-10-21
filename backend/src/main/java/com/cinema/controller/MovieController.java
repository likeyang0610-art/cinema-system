package com.cinema.controller;

import com.cinema.common.BusinessException;
import com.cinema.common.Result;
import com.cinema.dto.MovieVO;
import com.cinema.dto.ReviewCreateRequest;
import com.cinema.entity.Movie;
import com.cinema.entity.Review;
import com.cinema.mapper.ReviewMapper;
import com.cinema.service.AuthService;
import com.cinema.service.MovieService;
import org.springframework.web.bind.annotation.*;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/movies")
public class MovieController {

    private final MovieService movieService;
    private final ReviewMapper reviewMapper;
    private final AuthService authService;

    public MovieController(MovieService movieService, ReviewMapper reviewMapper, AuthService authService) {
        this.movieService = movieService;
        this.reviewMapper = reviewMapper;
        this.authService = authService;
    }

    @GetMapping
    public Result<List<MovieVO>> list(@RequestParam(required = false) String keyword,
                                      @RequestParam(required = false) Integer status) {
        return Result.ok(movieService.list(keyword, status));
    }

    @GetMapping("/{id}")
    public Result<Movie> detail(@PathVariable Long id) {
        return Result.ok(movieService.detail(id));
    }

    @GetMapping("/{id}/reviews")
    public Result<Map<String, Object>> reviews(@PathVariable Long id,
                                               @RequestParam(defaultValue = "1") int page,
                                               @RequestParam(defaultValue = "15") int size) {
        if (page < 1) page = 1;
        if (size < 1 || size > 100) size = 15;
        long total = reviewMapper.countByMovie(id);
        BigDecimal avg = reviewMapper.avgRatingByMovie(id);
        int offset = (page - 1) * size;
        List<Map<String, Object>> list = reviewMapper.listByMoviePage(id, offset, size);
        Map<String, Object> result = new HashMap<>();
        result.put("total", total);
        result.put("avgRating", avg == null ? BigDecimal.ZERO : avg);
        result.put("list", list);
        return Result.ok(result);
    }

    @PostMapping("/{id}/reviews")
    public Result<Review> addReview(@PathVariable Long id,
                                    @RequestBody ReviewCreateRequest req,
                                    @RequestHeader(value = "Authorization", required = false) String auth) {
        Long userId = currentUserId(auth);
        if (userId == null) {
            throw new BusinessException(401, "请先登录后再评价");
        }
        if (movieService.detail(id) == null) {
            throw new BusinessException("电影不存在");
        }
        if (req.getRating() == null || req.getRating() < 1 || req.getRating() > 5) {
            throw new BusinessException("评分需为 1-5 星");
        }
        if (req.getContent() == null || req.getContent().trim().isEmpty()) {
            throw new BusinessException("请填写评价内容");
        }
        String content = req.getContent().trim();
        if (content.length() > 500) {
            throw new BusinessException("评价内容不能超过 500 字");
        }
        Review review = new Review();
        review.setUserId(userId);
        review.setMovieId(id);
        review.setRating(req.getRating());
        review.setContent(content);
        review.setCreateTime(LocalDateTime.now());
        reviewMapper.insert(review);
        return Result.ok(review);
    }

    private Long currentUserId(String authHeader) {
        if (authHeader == null || !authHeader.startsWith("Bearer ")) {
            return null;
        }
        return authService.getUserId(authHeader.substring(7).trim());
    }
}