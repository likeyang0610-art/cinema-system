package com.cinema.dto;

import lombok.Data;

@Data
public class MovieSaveRequest {
    private Long id;
    private String title;
    private String genre;
    private String language;
    private Integer duration;
    private String director;
    private String actors;
    private String releaseDate;
    private String offlineDate;
    private java.math.BigDecimal basePrice;
    private String description;
    private String posterUrl;
    private Integer status;
}
