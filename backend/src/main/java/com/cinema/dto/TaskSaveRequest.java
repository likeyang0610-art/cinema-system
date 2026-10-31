package com.cinema.dto;

import lombok.Data;
import java.math.BigDecimal;
import java.time.LocalDate;

@Data
public class TaskSaveRequest {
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
}
