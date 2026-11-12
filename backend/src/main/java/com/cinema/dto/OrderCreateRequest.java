package com.cinema.dto;

import lombok.Data;

import java.util.List;

@Data
public class OrderCreateRequest {
    private Long userId;
    private Long sessionId;
    private List<Long> seatIds;
    private String orderType;
    private Long ticketTierId;
    private Integer quantity;
}
