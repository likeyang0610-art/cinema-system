package com.cinema.mapper;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;
import com.cinema.entity.User;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Param;

public interface UserMapper extends BaseMapper<User> {
    @Select("SELECT * FROM `user` WHERE id = #{userId} FOR UPDATE")
    User selectForUpdate(@Param("userId") Long userId);
}
