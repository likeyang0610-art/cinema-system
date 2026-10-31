package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.time.LocalDate;

@Data
@TableName("reward_task")
public class RewardTask {
    @TableId(type = IdType.AUTO)
    private Long id;
    private String title;
    private String description;
    private String taskType;
    private String rewardType;
    private BigDecimal rewardAmount;
    private BigDecimal discountRate;
    private BigDecimal minAmount;
    private Integer targetCount;
    private LocalDate startDate;
    private LocalDate endDate;
    private Integer status;
    private LocalDateTime createTime;
}
