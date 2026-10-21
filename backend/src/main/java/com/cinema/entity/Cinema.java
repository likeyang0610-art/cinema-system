package com.cinema.entity;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

@Data
@TableName("cinema")
public class Cinema {
    @TableId(type = IdType.AUTO)
    private Long id;
    private String city;
    private String brand;
    private String district;
    private String name;
    private String address;
    private String phone;
}
