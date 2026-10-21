package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.SeatReservation;
import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Param;

import java.util.List;

public interface SeatReservationMapper extends BaseMapper<SeatReservation> {

    @Insert("<script>" +
            "INSERT INTO seat_reservation(session_id, seat_id, order_id, expire_time, create_time) VALUES " +
            "<foreach collection='items' item='item' separator=','>" +
            "(#{item.sessionId}, #{item.seatId}, #{item.orderId}, #{item.expireTime}, #{item.createTime})" +
            "</foreach>" +
            "</script>")
    int batchInsert(@Param("items") List<SeatReservation> items);

    @Delete("<script>" +
            "DELETE FROM seat_reservation WHERE order_id = #{orderId} " +
            "AND seat_id IN " +
            "<foreach collection='seatIds' item='seatId' open='(' separator=',' close=')'>#{seatId}</foreach>" +
            "</script>")
    int deleteByOrderAndSeatIds(@Param("orderId") Long orderId,
                                @Param("seatIds") List<Long> seatIds);
}
