package com.cinema.dto;

import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;

@Data
public class MovieVO {
    private Long id;
    private String title;
    private String genre;
    private String language;
    private Integer duration;
    private String director;
    private String actors;
    private LocalDate releaseDate;
    private LocalDate offlineDate;
    private BigDecimal basePrice;
    private String description;
    private String posterUrl;
    private Integer status;
    private BigDecimal avgRating;
}
