package com.cinema.dto;

import lombok.Data;

@Data
public class PaymentRequest {
    private String paymentMethod;
    private Long couponId;
}
