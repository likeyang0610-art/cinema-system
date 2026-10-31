package com.cinema.controller;

import com.cinema.common.Result;
import com.cinema.dto.MovieSaveRequest;
import com.cinema.dto.TaskSaveRequest;
import com.cinema.entity.Hall;
import com.cinema.entity.Movie;
import com.cinema.entity.Session;
import com.cinema.mapper.HallMapper;
import com.cinema.mapper.CinemaMapper;
import com.cinema.mapper.SessionMapper;
import com.cinema.mapper.SeatMapper;
import com.cinema.service.MovieService;
import com.cinema.service.OrderService;
import com.cinema.service.SessionService;
import com.cinema.service.AccountService;
import com.cinema.service.SessionExcelImportService;
import com.cinema.service.MoviePosterStorageService;
import com.cinema.entity.RewardTask;
import com.cinema.entity.Cinema;
import org.springframework.web.multipart.MultipartFile;
import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import org.springframework.web.bind.annotation.*;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/admin")
public class AdminController {

    private final MovieService movieService;
    private final SessionService sessionService;
    private final OrderService orderService;
    private final HallMapper hallMapper;
    private final SessionMapper sessionMapper;
    private final SeatMapper seatMapper;
    private final AccountService accountService;
    private final CinemaMapper cinemaMapper;
    private final SessionExcelImportService sessionExcelImportService;
    private final MoviePosterStorageService moviePosterStorageService;

    public AdminController(MovieService movieService, SessionService sessionService,
                           OrderService orderService, HallMapper hallMapper, SessionMapper sessionMapper,
                           SeatMapper seatMapper,
                           AccountService accountService, CinemaMapper cinemaMapper,
                           SessionExcelImportService sessionExcelImportService,
                           MoviePosterStorageService moviePosterStorageService) {
        this.movieService = movieService;
        this.sessionService = sessionService;
        this.orderService = orderService;
        this.hallMapper = hallMapper;
        this.sessionMapper = sessionMapper;
        this.seatMapper = seatMapper;
        this.accountService = accountService;
        this.cinemaMapper = cinemaMapper;
        this.sessionExcelImportService = sessionExcelImportService;
        this.moviePosterStorageService = moviePosterStorageService;
    }

    @GetMapping("/movies")
    public Result<Map<String, Object>> movies(@RequestParam(defaultValue = "1") int page,
                                              @RequestParam(defaultValue = "30") int size) {
        return Result.ok(movieService.adminPage(page, size));
    }

    @GetMapping("/movies/options")
    public Result<List<Movie>> movieOptions() {
        return Result.ok(movieService.adminList());
    }

    @PostMapping("/movies")
    public Result<Void> saveMovie(@RequestBody MovieSaveRequest req) {
        movieService.save(req);
        return Result.ok();
    }

    @PostMapping(value = "/movies/posters", consumes = "multipart/form-data")
    public Result<Map<String, String>> uploadMoviePoster(@RequestParam("file") MultipartFile file)
            throws java.io.IOException {
        return Result.ok(Map.of("url", moviePosterStorageService.store(file)));
    }

    @DeleteMapping("/movies/{id}")
    public Result<Void> deleteMovie(@PathVariable Long id) {
        movieService.delete(id);
        return Result.ok();
    }

    @GetMapping("/halls")
    public Result<List<Hall>> halls() {
        return Result.ok(hallMapper.selectList(null));
    }

    @PostMapping("/halls")
    @Transactional
    public Result<Hall> createHall(@RequestBody Hall hall) {
        validateHall(hall);
        hall.setId(null);
        hall.setCapacity(hall.getRowsNo() * hall.getColsNo());
        hallMapper.insert(hall);
        initializeSeatsIfMissing(hall);
        return Result.ok(hall);
    }

    @PutMapping("/halls/{id}")
    @Transactional
    public Result<Hall> updateHall(@PathVariable Long id, @RequestBody Hall input) {
        if (hallMapper.selectById(id) == null) throw new com.cinema.common.BusinessException("影厅不存在");
        validateHall(input);
        input.setId(id);
        input.setCapacity(input.getRowsNo() * input.getColsNo());
        hallMapper.updateById(input);
        initializeSeatsIfMissing(input);
        return Result.ok(input);
    }

    /** 新建影厅时按行列规格生成可售座位；对历史上已建但尚未初始化座位的影厅也可补齐。 */
    private void initializeSeatsIfMissing(Hall hall) {
        long existing = seatMapper.selectCount(new QueryWrapper<com.cinema.entity.Seat>()
                .eq("hall_id", hall.getId()));
        if (existing > 0) return;
        for (int row = 1; row <= hall.getRowsNo(); row++) {
            for (int col = 1; col <= hall.getColsNo(); col++) {
                com.cinema.entity.Seat seat = new com.cinema.entity.Seat();
                seat.setHallId(hall.getId());
                seat.setRowNo(row);
                seat.setColNo(col);
                seat.setSeatType("普通");
                seatMapper.insert(seat);
            }
        }
    }

    @DeleteMapping("/halls/{id}")
    public Result<Void> deleteHall(@PathVariable Long id) {
        if (hallMapper.selectById(id) == null) throw new com.cinema.common.BusinessException("影厅不存在");
        long sessionCount = sessionMapper.selectCount(new QueryWrapper<Session>().eq("hall_id", id));
        if (sessionCount > 0) throw new com.cinema.common.BusinessException("该影厅已有排片，不能删除");
        long seatCount = seatMapper.selectCount(new QueryWrapper<com.cinema.entity.Seat>().eq("hall_id", id));
        if (seatCount > 0) throw new com.cinema.common.BusinessException("该影厅仍有座位数据，不能删除");
        hallMapper.deleteById(id);
        return Result.ok();
    }

    @GetMapping("/cinemas")
    public Result<List<Cinema>> cinemas(@RequestParam(required = false) String city) {
        QueryWrapper<Cinema> query = new QueryWrapper<Cinema>().orderByAsc("district", "name");
        if (city != null && !city.isBlank()) query.eq("city", city.trim());
        return Result.ok(cinemaMapper.selectList(query));
    }

    @PostMapping("/cinemas")
    public Result<Cinema> createCinema(@RequestBody Cinema cinema) {
        validateCinema(cinema);
        cinema.setId(null);
        cinemaMapper.insert(cinema);
        return Result.ok(cinema);
    }

    @PutMapping("/cinemas/{id}")
    public Result<Cinema> updateCinema(@PathVariable Long id, @RequestBody Cinema input) {
        if (cinemaMapper.selectById(id) == null) throw new com.cinema.common.BusinessException("影院不存在");
        validateCinema(input);
        input.setId(id);
        cinemaMapper.updateById(input);
        return Result.ok(input);
    }

    @DeleteMapping("/cinemas/{id}")
    public Result<Void> deleteCinema(@PathVariable Long id) {
        if (cinemaMapper.selectById(id) == null) throw new com.cinema.common.BusinessException("影院不存在");
        long hallCount = hallMapper.selectCount(new QueryWrapper<Hall>().eq("cinema_id", id));
        if (hallCount > 0) throw new com.cinema.common.BusinessException("该影院下仍有影厅，请先处理影厅后再删除");
        cinemaMapper.deleteById(id);
        return Result.ok();
    }

    private void validateCinema(Cinema cinema) {
        if (cinema == null || cinema.getCity() == null || cinema.getCity().isBlank()
                || cinema.getName() == null || cinema.getName().isBlank()) {
            throw new com.cinema.common.BusinessException("请填写城市和影院名称");
        }
        cinema.setCity(cinema.getCity().trim());
        cinema.setName(cinema.getName().trim());
        if (cinema.getBrand() != null) cinema.setBrand(cinema.getBrand().trim());
        if (cinema.getDistrict() != null) cinema.setDistrict(cinema.getDistrict().trim());
        if (cinema.getAddress() != null) cinema.setAddress(cinema.getAddress().trim());
        if (cinema.getPhone() != null) cinema.setPhone(cinema.getPhone().trim());
    }

    private void validateHall(Hall hall) {
        if (hall == null || hall.getCinemaId() == null || hall.getName() == null || hall.getName().isBlank()
                || hall.getRowsNo() == null || hall.getColsNo() == null
                || hall.getRowsNo() < 1 || hall.getColsNo() < 1) {
            throw new com.cinema.common.BusinessException("请完整填写影院、影厅名称和座位规格");
        }
        if (cinemaMapper.selectById(hall.getCinemaId()) == null) {
            throw new com.cinema.common.BusinessException("所属影院不存在");
        }
        hall.setName(hall.getName().trim());
        if (hall.getHallType() == null || hall.getHallType().isBlank()) hall.setHallType("普通");
        hall.setHallType(hall.getHallType().trim());
    }

    @GetMapping("/sessions")
    public Result<Map<String, Object>> sessions(@RequestParam(defaultValue = "1") int page,
                                                @RequestParam(defaultValue = "30") int size,
                                                @RequestParam(required = false) Long movieId,
                                                @RequestParam(required = false) Long hallId,
                                                @RequestParam(required = false) Long cinemaId,
                                                @RequestParam(required = false) String city) {
        int safePage = Math.max(page, 1);
        int safeSize = Math.min(Math.max(size, 1), 100);
        Map<String, Object> result = new java.util.HashMap<>();
        result.put("list", sessionMapper.listAdminPage(movieId, cinemaId, hallId, city, (safePage - 1) * safeSize, safeSize));
        result.put("total", sessionMapper.countAdmin(movieId, cinemaId, hallId, city));
        return Result.ok(result);
    }

    @PostMapping("/sessions")
    public Result<Void> createSession(@RequestBody Session s) {
        sessionService.create(s);
        return Result.ok();
    }

    @PostMapping(value = "/sessions/import", consumes = "multipart/form-data")
    public Result<Map<String, Object>> importSessions(@RequestParam("file") MultipartFile file,
                                                       @RequestParam String city) throws java.io.IOException {
        return Result.ok(sessionExcelImportService.importFile(file, city));
    }

    @GetMapping("/orders")
    public Result<Map<String, Object>> orders(@RequestParam(defaultValue = "1") int page,
                                              @RequestParam(defaultValue = "20") int size) {
        return Result.ok(orderService.allOrdersPage(page, size));
    }

    @GetMapping("/tasks")
    public Result<List<Map<String, Object>>> tasks() {
        return Result.ok(accountService.adminTasks());
    }

    @PostMapping("/tasks")
    public Result<RewardTask> createTask(@RequestBody TaskSaveRequest request) {
        return Result.ok(accountService.createTask(request));
    }

    @PutMapping("/tasks/{taskId}")
    public Result<RewardTask> updateTask(@PathVariable Long taskId, @RequestBody TaskSaveRequest request) {
        return Result.ok(accountService.updateTask(taskId, request));
    }

    @PutMapping("/tasks/{taskId}/reset")
    public Result<RewardTask> resetTask(@PathVariable Long taskId, @RequestBody TaskSaveRequest request) {
        return Result.ok(accountService.resetTask(taskId, request));
    }

    @PutMapping("/tasks/{taskId}/status")
    public Result<RewardTask> setTaskStatus(@PathVariable Long taskId, @RequestBody Map<String, Integer> request) {
        return Result.ok(accountService.setTaskStatus(taskId, request.get("status")));
    }

    @DeleteMapping("/tasks/{taskId}")
    public Result<Void> deleteTask(@PathVariable Long taskId) {
        accountService.deleteTask(taskId);
        return Result.ok();
    }
}
