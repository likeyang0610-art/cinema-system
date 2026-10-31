package com.cinema.controller;

import com.cinema.common.BusinessException;
import com.cinema.common.Result;
import com.cinema.dto.ProfileUpdateRequest;
import com.cinema.dto.RechargeRequest;
import com.cinema.entity.Coupon;
import com.cinema.entity.User;
import com.cinema.service.AccountService;
import com.cinema.service.AuthService;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/account")
public class AccountController {
    private final AccountService accountService;
    private final AuthService authService;

    public AccountController(AccountService accountService, AuthService authService) {
        this.accountService = accountService;
        this.authService = authService;
    }

    @GetMapping("/profile")
    public Result<User> profile(@RequestHeader(value = "Authorization", required = false) String token) {
        return Result.ok(accountService.profile(requireUser(token)));
    }

    @PutMapping("/profile")
    public Result<User> updateProfile(@RequestHeader(value = "Authorization", required = false) String token,
                                      @RequestBody ProfileUpdateRequest request) {
        return Result.ok(accountService.updateProfile(requireUser(token), request));
    }

    @GetMapping("/wallet")
    public Result<Map<String, Object>> wallet(@RequestHeader(value = "Authorization", required = false) String token,
                                              @RequestParam(defaultValue = "1") int page,
                                              @RequestParam(defaultValue = "10") int size) {
        return Result.ok(accountService.wallet(requireUser(token), page, size));
    }

    @PostMapping("/wallet/recharge")
    public Result<User> recharge(@RequestHeader(value = "Authorization", required = false) String token,
                                 @RequestBody RechargeRequest request) {
        return Result.ok(accountService.recharge(requireUser(token), request.getAmount(), request.getPaymentMethod()));
    }

    @GetMapping("/favorites")
    public Result<List<Map<String, Object>>> favorites(
            @RequestHeader(value = "Authorization", required = false) String token) {
        return Result.ok(accountService.favorites(requireUser(token)));
    }

    @PostMapping("/favorites/{movieId}")
    public Result<Void> addFavorite(
            @RequestHeader(value = "Authorization", required = false) String token,
            @PathVariable Long movieId) {
        accountService.addFavorite(requireUser(token), movieId);
        return Result.ok();
    }

    @DeleteMapping("/favorites/{movieId}")
    public Result<Void> removeFavorite(
            @RequestHeader(value = "Authorization", required = false) String token,
            @PathVariable Long movieId) {
        accountService.removeFavorite(requireUser(token), movieId);
        return Result.ok();
    }

    @GetMapping("/tasks")
    public Result<List<Map<String, Object>>> tasks(@RequestHeader(value = "Authorization", required = false) String token) {
        return Result.ok(accountService.userTasks(requireUser(token)));
    }

    @PostMapping("/tasks/{taskId}/complete")
    public Result<Coupon> completeTask(@RequestHeader(value = "Authorization", required = false) String token,
                                       @PathVariable Long taskId) {
        return Result.ok(accountService.completeTask(requireUser(token), taskId));
    }

    private Long requireUser(String token) {
        if (token != null && token.startsWith("Bearer ")) token = token.substring(7);
        Long userId = authService.getUserId(token);
        if (userId == null) throw new BusinessException(401, "请先登录");
        return userId;
    }
}
