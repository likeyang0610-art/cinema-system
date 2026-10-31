package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.UserTask;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import java.util.List;
import java.util.Map;

public interface UserTaskMapper extends BaseMapper<UserTask> {
    @Select("SELECT t.id,t.title,t.description,t.task_type AS taskType,t.reward_type AS rewardType,t.reward_amount AS rewardAmount," +
            "t.discount_rate AS discountRate,t.min_amount AS minAmount,t.target_count AS targetCount," +
            "t.start_date AS startDate,t.end_date AS endDate,t.status,t.create_time AS createTime, " +
            "COALESCE(ut.progress,0) AS progress, COALESCE(ut.status,0) AS claimStatus " +
            "FROM reward_task t LEFT JOIN user_task ut ON ut.task_id=t.id AND ut.user_id=#{userId} " +
            "WHERE t.status=1 AND (t.start_date IS NULL OR t.start_date <= CURDATE()) " +
            "AND (t.end_date IS NULL OR t.end_date >= CURDATE()) ORDER BY t.create_time DESC")
    List<Map<String, Object>> listForUser(@Param("userId") Long userId);

    @Select("<script>" +
            "SELECT COUNT(DISTINCT o.id) FROM orders o " +
            "WHERE o.user_id = #{userId} AND o.status = 1 " +
            "<if test='from != null'>AND o.pay_time &gt;= #{from} </if>" +
            "<if test='to != null'>AND o.pay_time &lt; #{to} </if>" +
            "</script>")
    long countPaidOrders(@Param("userId") Long userId,
                         @Param("from") java.time.LocalDateTime from,
                         @Param("to") java.time.LocalDateTime to);

    @Select("<script>" +
            "SELECT COUNT(DISTINCT o.id) FROM orders o JOIN session s ON s.id = o.session_id " +
            "WHERE o.user_id = #{userId} AND o.status = 1 AND s.show_time &lt;= NOW() " +
            "<if test='from != null'>AND s.show_time &gt;= #{from} </if>" +
            "<if test='to != null'>AND s.show_time &lt; #{to} </if>" +
            "</script>")
    long countWatchedOrders(@Param("userId") Long userId,
                            @Param("from") java.time.LocalDateTime from,
                            @Param("to") java.time.LocalDateTime to);
}
