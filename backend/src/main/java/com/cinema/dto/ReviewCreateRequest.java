package com.cinema.dto;

import lombok.Data;

@Data
public class ReviewCreateRequest {
    private Integer rating;
    private String content;
}