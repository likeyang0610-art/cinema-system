package com.cinema.controller;

import com.cinema.common.Result;
import com.cinema.service.StatsService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/stats")
public class StatsController {

    private final StatsService statsService;

    public StatsController(StatsService statsService) {
        this.statsService = statsService;
    }

    @GetMapping("/box-office")
    public Result<List<Map<String, Object>>> boxOffice(@RequestParam(required = false) String from,
                                                       @RequestParam(required = false) String to,
                                                       @RequestParam(defaultValue = "time") String dimension,
                                                       @RequestParam(required = false) Long movieId) {
        if (from != null && from.trim().isEmpty()) from = null;
        if (to != null && to.trim().isEmpty()) to = null;
        return Result.ok(statsService.boxOffice(from, to, dimension, movieId));
    }

    @GetMapping("/movie-rank")
    public Result<List<Map<String, Object>>> movieRank(@RequestParam(required = false) String from,
                                                       @RequestParam(required = false) String to,
                                                       @RequestParam(defaultValue = "time") String dimension,
                                                       @RequestParam(required = false) Long movieId) {
        if (from != null && from.trim().isEmpty()) from = null;
        if (to != null && to.trim().isEmpty()) to = null;
        return Result.ok(statsService.movieRank(from, to, dimension, movieId));
    }

    @GetMapping("/occupancy")
    public Result<List<Map<String, Object>>> occupancy(@RequestParam(required = false) String from,
                                                       @RequestParam(required = false) String to,
                                                       @RequestParam(required = false) Long movieId) {
        if (from != null && from.trim().isEmpty()) from = null;
        if (to != null && to.trim().isEmpty()) to = null;
        return Result.ok(statsService.occupancy(from, to, movieId));
    }

    @GetMapping("/hourly")
    public Result<List<Map<String, Object>>> hourly(@RequestParam(required = false) String from,
                                                    @RequestParam(required = false) String to,
                                                    @RequestParam(required = false) Long movieId) {
        if (from != null && from.trim().isEmpty()) from = null;
        if (to != null && to.trim().isEmpty()) to = null;
        return Result.ok(statsService.hourly(from, to, movieId));
    }

    @GetMapping("/audience")
    public Result<Map<String, Object>> audience(@RequestParam(required = false) Long movieId) {
        return Result.ok(statsService.audience(movieId));
    }

    @GetMapping("/heat")
    public Result<List<Map<String, Object>>> heat(@RequestParam(required = false) String from,
                                                  @RequestParam(required = false) String to,
                                                  @RequestParam(required = false) Long movieId) {
        if (from != null && from.trim().isEmpty()) from = null;
        if (to != null && to.trim().isEmpty()) to = null;
        return Result.ok(statsService.heat(from, to, movieId));
    }

    @GetMapping("/today-summary")
    public Result<Map<String, Object>> todaySummary() {
        return Result.ok(statsService.todaySummary());
    }
}
