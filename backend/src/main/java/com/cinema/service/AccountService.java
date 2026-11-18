package com.cinema.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.UpdateWrapper;
import org.springframework.scheduling.annotation.Scheduled;
import com.cinema.common.BusinessException;
import com.cinema.dto.ProfileUpdateRequest;
import com.cinema.dto.TaskSaveRequest;
import com.cinema.entity.Coupon;
import com.cinema.entity.RewardTask;
import com.cinema.entity.User;
import com.cinema.entity.UserTask;
import com.cinema.entity.WalletTransaction;
import com.cinema.mapper.CouponMapper;
import com.cinema.mapper.RewardTaskMapper;
import com.cinema.mapper.ReviewMapper;
import com.cinema.mapper.UserMapper;
import com.cinema.mapper.UserTaskMapper;
import com.cinema.mapper.WalletTransactionMapper;
import com.cinema.mapper.MovieMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Service
public class AccountService {
    private final UserMapper userMapper;
    private final CouponMapper couponMapper;
    private final RewardTaskMapper rewardTaskMapper;
    private final ReviewMapper reviewMapper;
    private final UserTaskMapper userTaskMapper;
    private final WalletTransactionMapper walletTransactionMapper;
    private final MovieMapper movieMapper;

    public AccountService(UserMapper userMapper, CouponMapper couponMapper,
                          RewardTaskMapper rewardTaskMapper, ReviewMapper reviewMapper,
                          UserTaskMapper userTaskMapper,
                          WalletTransactionMapper walletTransactionMapper,
                          MovieMapper movieMapper) {
        this.userMapper = userMapper;
        this.couponMapper = couponMapper;
        this.rewardTaskMapper = rewardTaskMapper;
        this.reviewMapper = reviewMapper;
        this.userTaskMapper = userTaskMapper;
        this.walletTransactionMapper = walletTransactionMapper;
        this.movieMapper = movieMapper;
    }

    public User profile(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) throw new BusinessException("用户不存在");
        user.setPassword(null);
        return user;
    }

    public User updateProfile(Long userId, ProfileUpdateRequest request) {
        if (request.getAge() != null && (request.getAge() < 1 || request.getAge() > 120)) {
            throw new BusinessException("年龄应在 1 到 120 岁之间");
        }
        if (request.getGender() != null && !List.of("男", "女", "保密").contains(request.getGender())) {
            throw new BusinessException("请选择正确的性别");
        }
        User user = userMapper.selectById(userId);
        if (user == null) throw new BusinessException("用户不存在");

        // updateById 默认忽略 null 字段，无法保存“清空邮箱/性别/头像”等操作；
        // 使用 UpdateWrapper 显式 set，允许用户把可选资料真正置为 NULL。
        UpdateWrapper<User> update = new UpdateWrapper<>();
        update.eq("id", userId)
                .set("real_name", clean(request.getRealName()))
                .set("phone", clean(request.getPhone()))
                .set("email", clean(request.getEmail()))
                .set("gender", clean(request.getGender()))
                .set("age", request.getAge())
                .set("avatar_url", clean(request.getAvatarUrl()));
        userMapper.update(null, update);
        return profile(userId);
    }

    public Map<String, Object> wallet(Long userId, int page, int size) {
        expireCoupons(userId);
        int safePage = Math.max(page, 1);
        int safeSize = Math.min(Math.max(size, 1), 50);
        User user = profile(userId);
        List<Coupon> coupons = couponMapper.selectList(new QueryWrapper<Coupon>()
                .eq("user_id", userId)
                .eq("status", 0)
                .and(q -> q.isNull("expire_time").or().ge("expire_time", LocalDate.now()))
                .orderByAsc("expire_time"));
        List<WalletTransaction> transactions = walletTransactionMapper.selectList(
                new QueryWrapper<WalletTransaction>().eq("user_id", userId)
                        .orderByDesc("create_time").orderByDesc("id")
                        .last("LIMIT " + ((safePage - 1) * safeSize) + "," + safeSize));
        long transactionTotal = walletTransactionMapper.selectCount(
                new QueryWrapper<WalletTransaction>().eq("user_id", userId));
        Map<String, Object> result = new HashMap<>();
        result.put("balance", user.getBalance() == null ? BigDecimal.ZERO : user.getBalance());
        result.put("points", user.getPoints() == null ? 0 : user.getPoints());
        result.put("coupons", coupons);
        result.put("transactions", transactions);
        result.put("transactionTotal", transactionTotal);
        result.put("transactionPage", safePage);
        result.put("transactionPageSize", safeSize);
        return result;
    }

    public List<Map<String, Object>> favorites(Long userId) {
        profile(userId);
        return movieMapper.listFavorites(userId);
    }

    public void addFavorite(Long userId, Long movieId) {
        profile(userId);
        if (movieId == null || movieMapper.selectById(movieId) == null) {
            throw new BusinessException("影片不存在");
        }
        movieMapper.addFavorite(userId, movieId);
    }

    public void removeFavorite(Long userId, Long movieId) {
        movieMapper.removeFavorite(userId, movieId);
    }

    @Transactional
    public User recharge(Long userId, BigDecimal amount, String paymentMethod) {
        if (amount == null || amount.compareTo(new BigDecimal("1")) < 0 || amount.compareTo(new BigDecimal("5000")) > 0) {
            throw new BusinessException("单次充值金额应在 1 到 5000 元之间");
        }
        String method = paymentMethod == null ? "" : paymentMethod.trim().toUpperCase();
        if (!"WECHAT".equals(method) && !"ALIPAY".equals(method)) {
            throw new BusinessException("请选择支付宝或微信支付");
        }
        User user = userMapper.selectForUpdate(userId);
        if (user == null) throw new BusinessException("用户不存在");
        BigDecimal balance = (user.getBalance() == null ? BigDecimal.ZERO : user.getBalance()).add(amount);
        user.setBalance(balance);
        userMapper.updateById(user);
        addTransaction(userId, "RECHARGE", amount, balance,
                "WECHAT".equals(method) ? "微信充值" : "支付宝充值", null, method);
        user.setPassword(null);
        return user;
    }

    public List<Map<String, Object>> userTasks(Long userId) {
        syncTaskStatuses();
        User user = userMapper.selectById(userId);
        if (user == null) throw new BusinessException("用户不存在");
        List<Map<String, Object>> rows = userTaskMapper.listForUser(userId);
        for (Map<String, Object> row : rows) {
            RewardTask task = taskFromRow(row);
            UserTask record = userTaskMapper.selectOne(new QueryWrapper<UserTask>()
                    .eq("user_id", userId).eq("task_id", task.getId()));
            TaskProgress measured = measureTask(userId, task, user);
            int storedProgress = record == null || record.getProgress() == null ? 0 : record.getProgress();
            int progress = measured.automatic() ? measured.progress() : storedProgress;
            int target = targetOf(task);
            row.put("progress", Math.min(target, Math.max(0, progress)));
            row.put("canClaim", (record != null && record.getStatus() != null && record.getStatus() == 1)
                    || (measured.automatic() && progress >= target));
            row.put("autoDetected", measured.automatic());
        }
        return rows;
    }

    @Transactional
    public Coupon completeTask(Long userId, Long taskId) {
        syncTaskStatuses();
        // 同一用户的领券请求串行化，防止并发请求重复发券。
        if (userMapper.selectForUpdate(userId) == null) throw new BusinessException("用户不存在");
        RewardTask task = rewardTaskMapper.selectById(taskId);
        if (task == null || task.getStatus() == null || task.getStatus() != 1) {
            throw new BusinessException("任务不存在或已下架");
        }
        LocalDate today = LocalDate.now();
        if (task.getStartDate() != null && today.isBefore(task.getStartDate())) {
            throw new BusinessException("任务尚未开始");
        }
        if (task.getEndDate() != null && today.isAfter(task.getEndDate())) {
            syncTaskStatuses();
            throw new BusinessException("任务已终止");
        }
        User user = userMapper.selectById(userId);
        if (user == null) throw new BusinessException("用户不存在");
        UserTask record = userTaskMapper.selectOne(new QueryWrapper<UserTask>()
                .eq("user_id", userId).eq("task_id", taskId));
        if (record != null && record.getStatus() != null && record.getStatus() == 1) {
            throw new BusinessException("该任务奖励已经领取");
        }
        TaskProgress measured = measureTask(userId, task, user);
        if (measured.automatic() && measured.progress() < targetOf(task)) {
            throw new BusinessException("任务尚未完成，请先达到目标次数");
        }
        if (record == null) {
            record = new UserTask();
            record.setUserId(userId);
            record.setTaskId(taskId);
            record.setProgress(task.getTargetCount() == null ? 1 : task.getTargetCount());
            record.setStatus(1);
            record.setCompleteTime(LocalDateTime.now());
            userTaskMapper.insert(record);
        } else {
            record.setProgress(task.getTargetCount() == null ? 1 : task.getTargetCount());
            record.setStatus(1);
            record.setCompleteTime(LocalDateTime.now());
            userTaskMapper.updateById(record);
        }
        Coupon coupon = new Coupon();
        coupon.setUserId(userId);
        coupon.setName(task.getTitle() + "奖励券");
        coupon.setCouponType(task.getRewardType());
        coupon.setAmount(task.getRewardAmount() == null ? BigDecimal.ZERO : task.getRewardAmount());
        coupon.setDiscountRate(task.getDiscountRate());
        coupon.setMinAmount(task.getMinAmount() == null ? BigDecimal.ZERO : task.getMinAmount());
        coupon.setExpireTime(LocalDate.now().plusDays(60));
        coupon.setStatus(0);
        coupon.setSourceTaskId(taskId);
        couponMapper.insert(coupon);
        return coupon;
    }

    private RewardTask taskFromRow(Map<String, Object> row) {
        RewardTask task = new RewardTask();
        task.setId(((Number) row.get("id")).longValue());
        task.setTitle((String) row.get("title"));
        task.setDescription((String) row.get("description"));
        task.setTaskType((String) row.get("taskType"));
        task.setTargetCount(row.get("targetCount") == null ? 1 : ((Number) row.get("targetCount")).intValue());
        Object startDate = row.get("startDate");
        Object endDate = row.get("endDate");
        task.setStartDate(asLocalDate(startDate));
        task.setEndDate(asLocalDate(endDate));
        return task;
    }

    private LocalDate asLocalDate(Object value) {
        if (value instanceof LocalDate date) return date;
        if (value instanceof java.sql.Date date) return date.toLocalDate();
        if (value != null) {
            try { return LocalDate.parse(value.toString()); } catch (java.time.format.DateTimeParseException ignored) { }
        }
        return null;
    }

    private int targetOf(RewardTask task) {
        return Math.max(1, task.getTargetCount() == null ? 1 : task.getTargetCount());
    }

    private TaskProgress measureTask(Long userId, RewardTask task, User user) {
        String type = task.getTaskType();
        LocalDateTime from = task.getStartDate() == null ? null : task.getStartDate().atStartOfDay();
        LocalDateTime to = task.getEndDate() == null ? null : task.getEndDate().plusDays(1).atStartOfDay();
        if ("PROFILE_COMPLETE".equals(type)) {
            boolean complete = user.getRealName() != null && !user.getRealName().isBlank()
                    && user.getEmail() != null && !user.getEmail().isBlank()
                    && user.getGender() != null && !user.getGender().isBlank() && !"保密".equals(user.getGender())
                    && user.getAge() != null;
            return new TaskProgress(complete ? 1 : 0, true);
        }
        if ("REVIEW_COUNT".equals(type)) {
            return new TaskProgress((int) Math.min(Integer.MAX_VALUE, reviewMapper.countByUser(userId, from, to)), true);
        }
        if ("WATCH_COUNT".equals(type)) {
            return new TaskProgress((int) Math.min(Integer.MAX_VALUE, userTaskMapper.countWatchedOrders(userId, from, to)), true);
        }
        if ("PURCHASE_COUNT".equals(type)) {
            return new TaskProgress((int) Math.min(Integer.MAX_VALUE, userTaskMapper.countPaidOrders(userId, from, to)), true);
        }
        return new TaskProgress(0, false);
    }

    private record TaskProgress(int progress, boolean automatic) { }

    public List<Map<String, Object>> adminTasks() {
        syncTaskStatuses();
        return rewardTaskMapper.listWithStats();
    }

    @Scheduled(initialDelay = 3000, fixedDelay = 60000)
    @Transactional
    public void syncTaskStatuses() {
        rewardTaskMapper.terminateExpiredTasks();
    }

    public RewardTask createTask(TaskSaveRequest request) {
        RewardTask task = new RewardTask();
        applyTaskRequest(task, request);
        task.setStatus(0);
        task.setCreateTime(LocalDateTime.now());
        rewardTaskMapper.insert(task);
        return task;
    }

    public RewardTask updateTask(Long taskId, TaskSaveRequest request) {
        RewardTask task = rewardTaskMapper.selectById(taskId);
        if (task == null) throw new BusinessException("任务不存在");
        applyTaskRequest(task, request);
        rewardTaskMapper.updateById(task);
        return task;
    }

    /**
     * 将已结束或未发布的任务作为新一轮活动复用。
     * 历史已发放的优惠券保留，但用户对该任务的进度和领取记录必须清空，
     * 避免旧活动的完成记录直接带入下一轮。
     */
    @Transactional
    public RewardTask resetTask(Long taskId, TaskSaveRequest request) {
        RewardTask task = rewardTaskMapper.selectById(taskId);
        if (task == null) throw new BusinessException("任务不存在");
        if (task.getStatus() != null && task.getStatus() == 1) {
            throw new BusinessException("请先终止发布中的任务，再进行重置");
        }
        applyTaskRequest(task, request);
        task.setStatus(0);
        userTaskMapper.delete(new QueryWrapper<UserTask>().eq("task_id", taskId));
        rewardTaskMapper.updateById(task);
        return task;
    }

    private void applyTaskRequest(RewardTask task, TaskSaveRequest request) {
        if (request.getTitle() == null || request.getTitle().isBlank()) throw new BusinessException("请填写任务名称");
        String taskType = request.getTaskType();
        if (!java.util.Set.of("PROFILE_COMPLETE", "WATCH_COUNT", "PURCHASE_COUNT", "REVIEW_COUNT").contains(taskType)) {
            throw new BusinessException("请选择有效的任务类型");
        }
        if (request.getStartDate() == null || request.getEndDate() == null) {
            throw new BusinessException("请选择任务开始日期和截止日期");
        }
        if (request.getEndDate().isBefore(request.getStartDate())) {
            throw new BusinessException("截止日期不能早于开始日期");
        }
        String type = "DISCOUNT".equalsIgnoreCase(request.getRewardType()) ? "DISCOUNT" : "CASH";
        if ("CASH".equals(type) && (request.getRewardAmount() == null || request.getRewardAmount().compareTo(BigDecimal.ZERO) <= 0)) {
            throw new BusinessException("请填写优惠券面额");
        }
        if ("DISCOUNT".equals(type) && (request.getDiscountRate() == null || request.getDiscountRate().compareTo(new BigDecimal("0.1")) < 0 || request.getDiscountRate().compareTo(BigDecimal.ONE) >= 0)) {
            throw new BusinessException("折扣率应在 0.1 到 1 之间");
        }
        task.setTitle(request.getTitle().trim());
        task.setDescription(clean(request.getDescription()));
        task.setTaskType(taskType);
        task.setRewardType(type);
        task.setRewardAmount(request.getRewardAmount() == null ? BigDecimal.ZERO : request.getRewardAmount());
        task.setDiscountRate(request.getDiscountRate());
        task.setMinAmount(request.getMinAmount() == null ? BigDecimal.ZERO : request.getMinAmount());
        task.setTargetCount("PROFILE_COMPLETE".equals(taskType) ? 1
                : (request.getTargetCount() == null ? 1 : Math.max(1, request.getTargetCount())));
        task.setStartDate(request.getStartDate());
        task.setEndDate(request.getEndDate());
    }

    public RewardTask setTaskStatus(Long taskId, Integer status) {
        RewardTask task = rewardTaskMapper.selectById(taskId);
        if (task == null) throw new BusinessException("任务不存在");
        if (status == null || (status != 1 && status != 2)) throw new BusinessException("任务只能发布或终止，不能返回未发布状态");
        if (task.getStatus() != null && task.getStatus().equals(status)) return task;
        if (status == 2 && (task.getStatus() == null || task.getStatus() != 1)) {
            throw new BusinessException("只有发布中的任务可以终止");
        }
        if (status == 1 && task.getEndDate() != null && LocalDate.now().isAfter(task.getEndDate())) {
            throw new BusinessException("任务截止日期已过，不能发布");
        }
        task.setStatus(status);
        rewardTaskMapper.updateById(task);
        return task;
    }

    @Transactional
    public void deleteTask(Long taskId) {
        RewardTask task = rewardTaskMapper.selectById(taskId);
        if (task == null) throw new BusinessException("任务不存在");
        userTaskMapper.delete(new QueryWrapper<UserTask>().eq("task_id", taskId));
        rewardTaskMapper.deleteById(taskId);
    }

    private void expireCoupons(Long userId) {
        List<Coupon> expired = couponMapper.selectList(new QueryWrapper<Coupon>()
                .eq("user_id", userId).eq("status", 0).lt("expire_time", LocalDate.now()));
        for (Coupon coupon : expired) {
            coupon.setStatus(2);
            couponMapper.updateById(coupon);
        }
    }

    private void addTransaction(Long userId, String type, BigDecimal amount, BigDecimal balance,
                                String description, Long orderId, String paymentMethod) {
        WalletTransaction transaction = new WalletTransaction();
        transaction.setUserId(userId);
        transaction.setTransactionType(type);
        transaction.setAmount(amount);
        transaction.setBalanceAfter(balance);
        transaction.setDescription(description);
        transaction.setPaymentMethod(paymentMethod);
        transaction.setOrderId(orderId);
        transaction.setCreateTime(LocalDateTime.now());
        walletTransactionMapper.insert(transaction);
    }

    private String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
