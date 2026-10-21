package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.Cinema;
import org.apache.ibatis.annotations.Select;

import java.util.List;

public interface CinemaMapper extends BaseMapper<Cinema> {
    @Select("SELECT DISTINCT city FROM cinema WHERE city IS NOT NULL AND city <> '' ORDER BY city")
    List<String> listCities();
}
