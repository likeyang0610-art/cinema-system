package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

@Data
@TableName("hall")
public class Hall {
    @TableId(type = IdType.AUTO)
    private Long id;
    private Long cinemaId;
    private String name;
    private String hallType;
    private Integer rowsNo;
    private Integer colsNo;
    private Integer capacity;
}
