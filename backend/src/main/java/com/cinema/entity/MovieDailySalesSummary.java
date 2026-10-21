package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Data
@TableName("movie_daily_sales_summary")
public class MovieDailySalesSummary {
    @TableId
    private LocalDate statDate;
    private Long movieId;
    private Long orderCount;
    private Long ticketCount;
    private Long presaleTicketCount;
    private Long regularTicketCount;
    private BigDecimal boxOffice;
    private BigDecimal presaleBoxOffice;
    private BigDecimal regularBoxOffice;
    private Long refundCount;
    private BigDecimal refundAmount;
    private LocalDateTime updateTime;
}
