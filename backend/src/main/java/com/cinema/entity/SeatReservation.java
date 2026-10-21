package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 场次座位预占事实。并发锁座由数据库上的
 * UNIQUE(session_id, seat_id) 完成，Java 负责事务编排和冲突转换。
 */
@Data
@TableName("seat_reservation")
public class SeatReservation {
    @TableId(type = IdType.AUTO)
    private Long id;
    private Long sessionId;
    private Long seatId;
    private Long orderId;
    private LocalDateTime expireTime;
    private LocalDateTime createTime;
}
