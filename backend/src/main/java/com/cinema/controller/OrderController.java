package com.cinema.controller;

import com.cinema.common.BusinessException;
import com.cinema.common.Result;
import com.cinema.dto.OrderCreateRequest;
import com.cinema.dto.PaymentRequest;
import com.cinema.entity.Order;
import com.cinema.entity.User;
import com.cinema.service.AuthService;
import com.cinema.service.OrderService;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/orders")
public class OrderController {
    private final OrderService orderService;
    private final AuthService authService;

    public OrderController(OrderService orderService, AuthService authService) {
        this.orderService = orderService;
        this.authService = authService;
    }

    @PostMapping
    public Result<Order> create(@RequestBody OrderCreateRequest request,
                                @RequestHeader(value = "Authorization", required = false) String token) {
        request.setUserId(requireUser(token));
        return Result.ok(orderService.create(request));
    }

    @GetMapping("/my")
    public Result<List<Map<String, Object>>> my(@RequestHeader(value = "Authorization", required = false) String token) {
        return Result.ok(orderService.myOrders(requireUser(token)));
    }

    @PostMapping("/{id}/pay")
    public Result<Order> pay(@PathVariable Long id,
                             @RequestHeader(value = "Authorization", required = false) String token,
                             @RequestBody(required = false) PaymentRequest request) {
        return Result.ok(orderService.pay(id, requireUser(token), request));
    }

    @PostMapping("/{id}/cancel")
    public Result<Order> cancel(@PathVariable Long id,
                                @RequestHeader(value = "Authorization", required = false) String token) {
        return Result.ok(orderService.cancel(id, requireUser(token)));
    }

    @PostMapping("/{id}/refund")
    public Result<Order> refund(@PathVariable Long id,
                                @RequestHeader(value = "Authorization", required = false) String token) {
        return Result.ok(orderService.refund(id, requireUser(token)));
    }

    @PostMapping("/{id}/refund-items")
    public Result<Order> refundItems(@PathVariable Long id,
                                     @RequestHeader(value = "Authorization", required = false) String token,
                                     @RequestBody Map<String, List<Long>> request) {
        List<Long> itemIds = request == null ? null : request.get("itemIds");
        return Result.ok(orderService.refundItems(id, requireUser(token), itemIds));
    }

    private Long requireUser(String token) {
        if (token != null && token.startsWith("Bearer ")) token = token.substring(7);
        User user = authService.getUser(token);
        if (user == null || user.getStatus() == null || user.getStatus() != 1)
            throw new BusinessException(401, "请先登录有效账号");
        return user.getId();
    }
}
