package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.RewardTask;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import java.util.List;
import java.util.Map;

public interface RewardTaskMapper extends BaseMapper<RewardTask> {
    @Select("SELECT t.id,t.title,t.description,t.task_type AS taskType,t.reward_type AS rewardType,t.reward_amount AS rewardAmount," +
            "t.discount_rate AS discountRate,t.min_amount AS minAmount,t.target_count AS targetCount," +
            "t.start_date AS startDate,t.end_date AS endDate,t.status,t.create_time AS createTime, " +
            "COUNT(ut.id) AS participantCount, " +
            "SUM(CASE WHEN ut.status = 1 THEN 1 ELSE 0 END) AS completedCount " +
            "FROM reward_task t LEFT JOIN user_task ut ON ut.task_id=t.id " +
            "GROUP BY t.id ORDER BY t.create_time DESC")
    List<Map<String, Object>> listWithStats();

    @Update("UPDATE reward_task SET status = 2 WHERE status = 1 AND end_date < CURDATE()")
    int terminateExpiredTasks();
}
