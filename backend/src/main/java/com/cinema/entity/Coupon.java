package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;

@Data
@TableName("coupon")
public class Coupon {
    @TableId(type = IdType.AUTO)
    private Long id;
    private Long userId;
    private String name;
    private String couponType;
    private BigDecimal amount;
    private BigDecimal discountRate;
    private BigDecimal minAmount;
    private LocalDate expireTime;
    private Integer status;
    private Long sourceTaskId;
}
