package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.math.BigDecimal;
import java.time.LocalDate;

@Data
@TableName("movie")
public class Movie {
    @TableId(type = IdType.AUTO)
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
}
