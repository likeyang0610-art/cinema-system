package com.cinema.service;

import com.cinema.common.BusinessException;
import com.cinema.dto.OrderCreateRequest;
import com.cinema.dto.PaymentRequest;
import com.cinema.entity.Coupon;
import com.cinema.entity.Order;
import com.cinema.entity.OrderItem;
import com.cinema.entity.Seat;
import com.cinema.entity.Session;
import com.cinema.entity.User;
import com.cinema.entity.WalletTransaction;
import com.cinema.mapper.CouponMapper;
import com.cinema.mapper.MovieDailySalesSummaryMapper;
import com.cinema.mapper.OrderItemMapper;
import com.cinema.mapper.OrderMapper;
import com.cinema.mapper.SeatReservationMapper;
import com.cinema.mapper.SeatMapper;
import com.cinema.mapper.SessionMapper;
import com.cinema.mapper.UserMapper;
import com.cinema.mapper.WalletTransactionMapper;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class OrderService {
    private final ConcertService concertService;
    private final OrderMapper orderMapper;
    private final OrderItemMapper orderItemMapper;
    private final SessionMapper sessionMapper;
    private final SeatMapper seatMapper;
    private final UserMapper userMapper;
    private final CouponMapper couponMapper;
    private final WalletTransactionMapper walletTransactionMapper;
    private final SeatReservationMapper seatReservationMapper;
    private final MovieDailySalesSummaryMapper movieDailySalesSummaryMapper;

    public OrderService(ConcertService concertService, OrderMapper orderMapper, OrderItemMapper orderItemMapper,
                        SessionMapper sessionMapper, SeatMapper seatMapper,
                        UserMapper userMapper, CouponMapper couponMapper,
                        WalletTransactionMapper walletTransactionMapper,
                        SeatReservationMapper seatReservationMapper,
                        MovieDailySalesSummaryMapper movieDailySalesSummaryMapper) {
        this.concertService = concertService;
        this.orderMapper = orderMapper;
        this.orderItemMapper = orderItemMapper;
        this.sessionMapper = sessionMapper;
        this.seatMapper = seatMapper;
        this.userMapper = userMapper;
        this.couponMapper = couponMapper;
        this.walletTransactionMapper = walletTransactionMapper;
        this.seatReservationMapper = seatReservationMapper;
        this.movieDailySalesSummaryMapper = movieDailySalesSummaryMapper;
    }

    @Transactional(rollbackFor = Exception.class)
    public Order create(OrderCreateRequest request) {
        if ("CONCERT".equals(request.getOrderType())) return concertService.createOrder(request);
        if (request.getOrderType() != null && !"MOVIE".equals(request.getOrderType())) throw new BusinessException("订单类型无效");
        if (request.getSeatIds() == null || request.getSeatIds().isEmpty()) {
            throw new BusinessException("请选择座位");
        }
        Set<Long> uniqueSeats = new HashSet<>(request.getSeatIds());
        if (uniqueSeats.size() != request.getSeatIds().size())
            throw new BusinessException("座位不能重复");
        if (request.getSessionId() == null || request.getUserId() == null) {
            throw new BusinessException("用户或场次参数不完整");
        }

        if (userMapper.selectById(request.getUserId()) == null) {
            throw new BusinessException("用户不存在");
        }
        Session session = sessionMapper.selectById(request.getSessionId());
        if (session == null) throw new BusinessException("场次不存在");
        if (session.getStatus() == null || session.getStatus() != 1) {
            throw new BusinessException("该场次已停售");
        }
        ensureBeforeShow(session, "该场次已开场，不能购买电影票");

        List<Seat> seats = seatMapper.selectBatchIds(request.getSeatIds());
        if (seats.size() != uniqueSeats.size()
                || seats.stream().anyMatch(seat -> !session.getHallId().equals(seat.getHallId()))) {
            throw new BusinessException("座位不存在、重复或不属于该场次影厅");
        }

        LocalDateTime now = LocalDateTime.now();
        BigDecimal unitPrice = session.getPrice() == null ? BigDecimal.ZERO : session.getPrice();
        BigDecimal total = unitPrice.multiply(BigDecimal.valueOf(seats.size())).setScale(2, RoundingMode.HALF_UP);
        Order order = new Order();
        order.setOrderNo(generateOrderNo());
        order.setUserId(request.getUserId());
        order.setSessionId(request.getSessionId());
        order.setOrderType("MOVIE");
        order.setQuantity(seats.size());
        order.setOriginalPrice(total);
        order.setDiscountAmount(BigDecimal.ZERO);
        order.setTotalPrice(total);
        order.setStatus(0);
        order.setCreateTime(now);
        order.setExpireTime(now.plusMinutes(15));
        orderMapper.insert(order);

        List<com.cinema.entity.SeatReservation> reservations = seats.stream().map(seat -> {
            com.cinema.entity.SeatReservation reservation = new com.cinema.entity.SeatReservation();
            reservation.setSessionId(session.getId());
            reservation.setSeatId(seat.getId());
            reservation.setOrderId(order.getId());
            reservation.setExpireTime(order.getExpireTime());
            reservation.setCreateTime(now);
            return reservation;
        }).toList();
        try {
            // 并发仲裁点是 seat_reservation(session_id, seat_id) 唯一键，
            // 不先扫描已售座位，也不锁整场 session。冲突时当前事务整体回滚。
            seatReservationMapper.batchInsert(reservations);
        } catch (DuplicateKeyException ex) {
            throw new BusinessException("所选座位已被其他用户占用，请重新选择");
        }

        List<OrderItem> items = seats.stream().map(seat -> {
            OrderItem item = new OrderItem();
            item.setOrderId(order.getId());
            item.setSeatId(seat.getId());
            item.setPrice(unitPrice);
            item.setStatus(0);
            return item;
        }).toList();
        orderItemMapper.batchInsert(items);
        return order;
    }

    @Transactional(rollbackFor = Exception.class)
    public Order pay(Long orderId, Long userId, PaymentRequest request) {
        Order order = orderMapper.selectForUpdate(orderId);
        if (order == null) throw new BusinessException("订单不存在");
        if (!order.getUserId().equals(userId)) throw new BusinessException(403, "不能支付其他用户的订单");
        if (order.getStatus() != 0) throw new BusinessException("当前订单状态不可支付");
        LocalDateTime now = LocalDateTime.now();
        // 定时任务每30秒清理一次，这里仍需在支付入口再次判断，避免清理间隔内支付已超时订单。
        if ((order.getExpireTime() != null && !order.getExpireTime().isAfter(now))
                || (order.getExpireTime() == null && order.getCreateTime() != null
                && !order.getCreateTime().plusMinutes(15).isAfter(now))) {
            throw new BusinessException("订单支付时限已过，请刷新订单列表");
        }
        boolean concert = "CONCERT".equals(order.getOrderType());
        Session session = null;
        if (concert) concertService.ensureBeforeShow(order);
        else {
            session = sessionMapper.selectById(order.getSessionId());
            if (session == null) throw new BusinessException("场次不存在");
            ensureBeforeShow(session, "该场次已开场，订单不能继续支付");
        }

        String method = request == null || request.getPaymentMethod() == null
                ? "ALIPAY" : request.getPaymentMethod().trim().toUpperCase();
        if (!Set.of("WALLET", "WECHAT", "ALIPAY").contains(method)) throw new BusinessException("不支持的支付方式");

        BigDecimal original = order.getOriginalPrice() == null ? order.getTotalPrice() : order.getOriginalPrice();
        BigDecimal payable = original;
        Coupon coupon = null;
        if (request != null && request.getCouponId() != null) {
            coupon = couponMapper.selectForUpdate(request.getCouponId());
            if (coupon == null || coupon.getUserId() == null || !coupon.getUserId().equals(userId)
                    || coupon.getStatus() == null || coupon.getStatus() != 0) {
                throw new BusinessException("优惠券不可用");
            }
            if (coupon.getExpireTime() != null && coupon.getExpireTime().isBefore(LocalDate.now())) {
                coupon.setStatus(2);
                couponMapper.updateById(coupon);
                throw new BusinessException("优惠券已过期");
            }
            BigDecimal threshold = coupon.getMinAmount() == null ? BigDecimal.ZERO : coupon.getMinAmount();
            if (original.compareTo(threshold) < 0) throw new BusinessException("订单金额未达到优惠券使用门槛");
            if ("DISCOUNT".equalsIgnoreCase(coupon.getCouponType()) && coupon.getDiscountRate() != null) {
                payable = original.multiply(coupon.getDiscountRate());
            } else {
                payable = original.subtract(coupon.getAmount() == null ? BigDecimal.ZERO : coupon.getAmount());
            }
            payable = payable.max(BigDecimal.ZERO).setScale(2, RoundingMode.HALF_UP);
        }

        if ("WALLET".equals(method)) {
            User user = userMapper.selectForUpdate(userId);
            if (user == null) throw new BusinessException("用户不存在");
            BigDecimal balance = user.getBalance() == null ? BigDecimal.ZERO : user.getBalance();
            if (balance.compareTo(payable) < 0) throw new BusinessException("钱包余额不足，请先充值或选择其他支付方式");
            BigDecimal after = balance.subtract(payable);
            user.setBalance(after);
            userMapper.updateById(user);
            addWalletTransaction(userId, payable.negate(), after, concert ? "演唱会购票支付" : "电影票支付", orderId, "PAYMENT");
        }

        if (coupon != null) {
            coupon.setStatus(1);
            couponMapper.updateById(coupon);
            order.setCouponId(coupon.getId());
        }
        order.setOriginalPrice(original);
        order.setDiscountAmount(original.subtract(payable));
        order.setTotalPrice(payable);
        order.setPaymentMethod(method);
        order.setStatus(1);
        order.setPayTime(now);
        orderMapper.updateById(order);
        if (concert) return orderMapper.selectById(orderId);
        Session paidSession = session;
        boolean presale = paidSession.getShowTime() != null
                && paidSession.getShowTime().toLocalDate().isAfter(now.toLocalDate());
        long ticketCount = orderItemMapper.countValidByOrderId(orderId);
        movieDailySalesSummaryMapper.incrementPaid(
                now.toLocalDate(), paidSession.getMovieId(), ticketCount,
                presale ? ticketCount : 0, presale ? 0 : ticketCount,
                payable, presale ? payable : BigDecimal.ZERO,
                presale ? BigDecimal.ZERO : payable);
        return orderMapper.selectById(orderId);
    }

    @Transactional(rollbackFor = Exception.class)
    public Order cancel(Long orderId, Long userId) {
        Order order = orderMapper.selectForUpdate(orderId);
        if (order == null) throw new BusinessException("订单不存在");
        if (!order.getUserId().equals(userId)) throw new BusinessException(403, "不能取消其他用户的订单");
        if (order.getStatus() != 0) throw new BusinessException("只有待支付订单可以取消");
        order.setStatus(2);
        orderMapper.updateById(order);
        // 订单状态和座位预占必须在同一事务中释放，避免取消后座位仍不可售。
        orderMapper.releaseReservationsByOrderId(orderId);
        if ("CONCERT".equals(order.getOrderType())) concertService.release(order);
        return order;
    }

    @Transactional(rollbackFor = Exception.class)
    public Order refund(Long orderId, Long userId) {
        Order order = orderMapper.selectForUpdate(orderId);
        validateRefundOrder(order, userId);
        if ("CONCERT".equals(order.getOrderType())) {
            concertService.ensureBeforeShow(order);
            if ("WALLET".equalsIgnoreCase(order.getPaymentMethod()))
                refundToWallet(userId, order.getTotalPrice(), orderId, "演唱会全额退款");
            concertService.release(order);
            order.setStatus(3);
            order.setTotalPrice(BigDecimal.ZERO);
            orderMapper.updateById(order);
            return order;
        }
        Session session = sessionMapper.selectById(order.getSessionId());
        if (session == null) throw new BusinessException("场次不存在");
        ensureBeforeShow(session, "该场次已开场，不能退票");

        List<OrderItem> validItems = orderItemMapper.listValidByIds(orderId,
                orderItemMapper.listByOrder(orderId).stream()
                        .map(item -> ((Number) item.get("id")).longValue()).toList());
        long ticketCount = validItems.size();
        BigDecimal refundAmount = order.getTotalPrice() == null ? BigDecimal.ZERO : order.getTotalPrice();
        if ("WALLET".equalsIgnoreCase(order.getPaymentMethod())) {
            refundToWallet(userId, refundAmount, orderId, "电影票全额退款");
        }
        orderItemMapper.markAllRefunded(orderId);
        order.setStatus(3);
        order.setTotalPrice(BigDecimal.ZERO);
        orderMapper.updateById(order);
        orderMapper.releaseReservationsByOrderId(orderId);
        applyRefundSummary(order, session, -ticketCount, refundAmount.negate(), -1);
        return orderMapper.selectById(orderId);
    }

    @Transactional(rollbackFor = Exception.class)
    public Order refundItems(Long orderId, Long userId, List<Long> itemIds) {
        if (itemIds == null || itemIds.isEmpty()) throw new BusinessException("请选择要退的座位");
        Order order = orderMapper.selectForUpdate(orderId);
        validateRefundOrder(order, userId);
        if ("CONCERT".equals(order.getOrderType())) throw new BusinessException("演唱会订单请使用整单退款");
        if (order.getCouponId() != null) throw new BusinessException("使用优惠券的订单无法退款");
        if (new HashSet<>(itemIds).size() != itemIds.size()) {
            throw new BusinessException("退票座位不能重复");
        }
        Session session = sessionMapper.selectById(order.getSessionId());
        if (session == null) throw new BusinessException("场次不存在");
        ensureBeforeShow(session, "该场次已开场，不能退票");
        List<OrderItem> items = orderItemMapper.listValidByIds(orderId, itemIds);
        if (items.size() != itemIds.size()) {
            throw new BusinessException("退票座位不存在、重复或已退票");
        }
        BigDecimal refundAmount = items.stream().map(OrderItem::getPrice)
                .filter(java.util.Objects::nonNull).reduce(BigDecimal.ZERO, BigDecimal::add)
                .setScale(2, RoundingMode.HALF_UP);
        long remaining = orderItemMapper.countValidByOrderId(orderId) - items.size();
        orderItemMapper.markRefunded(orderId, itemIds);
        BigDecimal remainingTotal = (order.getTotalPrice() == null ? BigDecimal.ZERO : order.getTotalPrice())
                .subtract(refundAmount).max(BigDecimal.ZERO).setScale(2, RoundingMode.HALF_UP);
        order.setTotalPrice(remainingTotal);
        if (remaining == 0) order.setStatus(3);
        orderMapper.updateById(order);
        seatReservationMapper.deleteByOrderAndSeatIds(orderId,
                items.stream().map(OrderItem::getSeatId).toList());
        if ("WALLET".equalsIgnoreCase(order.getPaymentMethod())) {
            refundToWallet(userId, refundAmount, orderId, "电影票部分退款");
        }
        applyRefundSummary(order, session, -items.size(), refundAmount.negate(), remaining == 0 ? -1 : 0);
        return orderMapper.selectById(orderId);
    }

    private void validateRefundOrder(Order order, Long userId) {
        if (order == null) throw new BusinessException("订单不存在");
        if (!order.getUserId().equals(userId)) throw new BusinessException(403, "不能退其他用户的订单");
        if (order.getStatus() != 1) throw new BusinessException("只有已支付订单可以退票");
    }

    private void refundToWallet(Long userId, BigDecimal amount, Long orderId, String description) {
        User user = userMapper.selectForUpdate(userId);
        if (user == null) throw new BusinessException("用户不存在");
        BigDecimal balance = user.getBalance() == null ? BigDecimal.ZERO : user.getBalance();
        BigDecimal after = balance.add(amount);
        user.setBalance(after);
        userMapper.updateById(user);
        addWalletTransaction(userId, amount, after, description, orderId, "REFUND");
    }

    private void applyRefundSummary(Order order, Session session, long ticketDelta,
                                    BigDecimal boxOfficeDelta, long orderCountDelta) {
        LocalDate statDate = order.getPayTime() == null ? LocalDate.now() : order.getPayTime().toLocalDate();
        BigDecimal amount = boxOfficeDelta == null ? BigDecimal.ZERO : boxOfficeDelta;
        movieDailySalesSummaryMapper.applyRefund(
                statDate, session.getMovieId(), orderCountDelta, ticketDelta, 0,
                amount, BigDecimal.ZERO, amount.negate());
    }

    private String generateOrderNo() {
        return "ORD" + LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyyMMddHHmmssSSS"))
                + UUID.randomUUID().toString().replace("-", "").substring(0, 8).toUpperCase();
    }

    private void ensureBeforeShow(Session session, String message) {
        if (session.getShowTime() == null ||
                !session.getShowTime().isAfter(LocalDateTime.now())) {
            throw new BusinessException(message);
        }
    }

    public List<Map<String, Object>> myOrders(Long userId) {
        expirePendingOrders();
        List<Map<String, Object>> orders = orderMapper.listByUser(userId);
        fillItems(orders);
        return orders;
    }

    public List<Map<String, Object>> allOrders() {
        expirePendingOrders();
        List<Map<String, Object>> orders = orderMapper.listAllWithDetail();
        fillItems(orders);
        return orders;
    }

    public Map<String, Object> allOrdersPage(int page, int size) {
        expirePendingOrders();
        int safePage = Math.max(1, page);
        int safeSize = Math.min(100, Math.max(1, size));
        List<Map<String, Object>> orders = orderMapper.listAllWithDetailPage((safePage - 1) * safeSize, safeSize);
        fillItems(orders);
        Map<String, Object> result = new HashMap<>();
        result.put("list", orders);
        result.put("total", orderMapper.countAll());
        return result;
    }

    @Scheduled(initialDelay = 1000, fixedDelay = 30000)
    @Transactional
    public void expirePendingOrders() {
        LocalDateTime now = LocalDateTime.now();
        concertService.expireOrders();
        orderMapper.expirePendingOrders(now);
        orderMapper.releaseExpiredReservations(now);
    }

    private void fillItems(List<Map<String, Object>> orders) {
        if (orders == null || orders.isEmpty()) return;
        List<Long> orderIds = orders.stream().map(o -> ((Number) o.get("id")).longValue()).toList();
        List<Map<String, Object>> all = orderItemMapper.listByOrderIds(orderIds);
        Map<Long, List<Map<String, Object>>> grouped = all.stream()
                .collect(Collectors.groupingBy(it -> ((Number) it.get("orderId")).longValue()));
        for (Map<String, Object> order : orders) {
            Long id = ((Number) order.get("id")).longValue();
            order.put("items", grouped.getOrDefault(id, Collections.emptyList()));
        }
    }

    private void addWalletTransaction(Long userId, BigDecimal amount, BigDecimal balance,
                                      String description, Long orderId, String type) {
        WalletTransaction transaction = new WalletTransaction();
        transaction.setUserId(userId);
        transaction.setTransactionType(type);
        transaction.setAmount(amount);
        transaction.setBalanceAfter(balance);
        transaction.setDescription(description);
        transaction.setOrderId(orderId);
        transaction.setCreateTime(LocalDateTime.now());
        walletTransactionMapper.insert(transaction);
    }
}
