package com.cinema.dto;

import lombok.Data;
import java.math.BigDecimal;

@Data
public class RechargeRequest {
    private BigDecimal amount;
    /** 充值渠道：WECHAT 或 ALIPAY。 */
    private String paymentMethod;
}
