package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.OrderItem;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

public interface OrderItemMapper extends BaseMapper<OrderItem> {

    @Insert("<script>" +
            "INSERT INTO order_item(order_id, seat_id, price, status) VALUES " +
            "<foreach collection='items' item='item' separator=','>" +
            "(#{item.orderId}, #{item.seatId}, #{item.price}, 0)" +
            "</foreach>" +
            "</script>")
    int batchInsert(@Param("items") List<OrderItem> items);

    @Select("<script>" +
            "SELECT id, order_id AS orderId, seat_id AS seatId, price, status " +
            "FROM order_item WHERE order_id = #{orderId} AND status = 0 " +
            "AND id IN " +
            "<foreach collection='itemIds' item='itemId' open='(' separator=',' close=')'>#{itemId}</foreach>" +
            "</script>")
    List<OrderItem> listValidByIds(@Param("orderId") Long orderId,
                                   @Param("itemIds") List<Long> itemIds);

    @Select("SELECT COUNT(*) FROM order_item WHERE order_id = #{orderId} AND status = 0")
    long countValidByOrderId(@Param("orderId") Long orderId);

    @Update("UPDATE order_item SET status = 1 WHERE order_id = #{orderId} AND status = 0")
    int markAllRefunded(@Param("orderId") Long orderId);

    @Update("<script>" +
            "UPDATE order_item SET status = 1 WHERE order_id = #{orderId} " +
            "AND id IN " +
            "<foreach collection='itemIds' item='itemId' open='(' separator=',' close=')'>#{itemId}</foreach>" +
            "AND status = 0" +
            "</script>")
    int markRefunded(@Param("orderId") Long orderId,
                     @Param("itemIds") List<Long> itemIds);

    @Select("SELECT oi.id, oi.order_id AS orderId, oi.seat_id AS seatId, oi.price, oi.status, " +
            "s.row_no AS rowNo, s.col_no AS colNo, s.seat_type AS seatType " +
            "FROM order_item oi JOIN seat s ON oi.seat_id = s.id WHERE oi.order_id = #{orderId}")
    List<Map<String, Object>> listByOrder(Long orderId);

    @Select("<script>" +
            "SELECT oi.id, oi.order_id AS orderId, oi.seat_id AS seatId, oi.price, oi.status, " +
            "s.row_no AS rowNo, s.col_no AS colNo, s.seat_type AS seatType " +
            "FROM order_item oi JOIN seat s ON oi.seat_id = s.id " +
            "WHERE oi.order_id IN " +
            "<foreach collection='ids' item='id' open='(' separator=',' close=')'>#{id}</foreach>" +
            "</script>")
    List<Map<String, Object>> listByOrderIds(@Param("ids") List<Long> ids);
}
