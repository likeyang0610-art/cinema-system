package com.cinema.controller;

import com.cinema.common.Result;
import com.cinema.entity.Session;
import com.cinema.service.SessionService;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class SessionController {

    private final SessionService sessionService;

    public SessionController(SessionService sessionService) {
        this.sessionService = sessionService;
    }

    @GetMapping("/movies/{movieId}/sessions")
    public Result<List<Map<String, Object>>> listByMovie(@PathVariable Long movieId,
                                                          @RequestParam(required = false) Long cinemaId) {
        return Result.ok(cinemaId == null
                ? sessionService.listByMovie(movieId)
                : sessionService.listByMovieAndCinema(movieId, cinemaId));
    }

    @GetMapping("/movies/{movieId}/cinemas")
    public Result<List<Map<String, Object>>> listCinemasByMovie(@PathVariable Long movieId,
                                                                 @RequestParam(required = false) String city) {
        return Result.ok(sessionService.listCinemasByMovie(movieId, city));
    }

    @GetMapping("/cinemas/cities")
    public Result<List<String>> listCities() {
        return Result.ok(sessionService.listCities());
    }

    @GetMapping("/sessions/{id}/seats")
    public Result<Map<String, Object>> seats(@PathVariable Long id) {
        return Result.ok(sessionService.seats(id));
    }
}
