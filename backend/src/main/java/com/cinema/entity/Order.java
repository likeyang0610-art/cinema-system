package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDateTime;

@Data
@TableName("orders")
public class Order {
    @TableId(type = IdType.AUTO)
    private Long id;
    private String orderNo;
    private Long userId;
    private Long sessionId;
    private String orderType;
    private Long concertSessionId;
    private Long ticketTierId;
    private Integer quantity;
    private BigDecimal originalPrice;
    private BigDecimal discountAmount;
    private BigDecimal totalPrice;
    private String paymentMethod;
    private Long couponId;
    private Integer status;
    private LocalDateTime createTime;
    /** 待支付订单的锁座截止时间，超过后由定时任务自动取消。 */
    private LocalDateTime expireTime;
    private LocalDateTime payTime;
}
