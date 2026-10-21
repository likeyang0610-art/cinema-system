package com.cinema.service;

import com.baomidou.mybatisplus.core.conditions.update.UpdateWrapper;
import com.cinema.common.BusinessException;
import com.cinema.dto.ProfileUpdateRequest;
import com.cinema.entity.User;
import com.cinema.mapper.UserMapper;
import com.cinema.mapper.MovieMapper;
import org.springframework.stereotype.Service;
import java.util.List;
import java.util.Map;

@Service
public class AccountService {
    private final UserMapper userMapper;
    private final MovieMapper movieMapper;

    public AccountService(UserMapper userMapper, MovieMapper movieMapper) {
        this.userMapper = userMapper;
        this.movieMapper = movieMapper;
    }

    public User profile(Long userId) {
        User user = userMapper.selectById(userId);
        if (user == null) throw new BusinessException("用户不存在");
        user.setPassword(null);
        return user;
    }

    public User updateProfile(Long userId, ProfileUpdateRequest request) {
        if (request.getAge() != null && (request.getAge() < 1 || request.getAge() > 120)) {
            throw new BusinessException("年龄应在 1 到 120 岁之间");
        }
        if (request.getGender() != null && !List.of("男", "女", "保密").contains(request.getGender())) {
            throw new BusinessException("请选择正确的性别");
        }
        User user = userMapper.selectById(userId);
        if (user == null) throw new BusinessException("用户不存在");

        // updateById 默认忽略 null 字段，无法保存“清空邮箱/性别/头像”等操作；
        // 使用 UpdateWrapper 显式 set，允许用户把可选资料真正置为 NULL。
        UpdateWrapper<User> update = new UpdateWrapper<>();
        update.eq("id", userId)
                .set("real_name", clean(request.getRealName()))
                .set("phone", clean(request.getPhone()))
                .set("email", clean(request.getEmail()))
                .set("gender", clean(request.getGender()))
                .set("age", request.getAge())
                .set("avatar_url", clean(request.getAvatarUrl()));
        userMapper.update(null, update);
        return profile(userId);
    }

    public List<Map<String, Object>> favorites(Long userId) {
        profile(userId);
        return movieMapper.listFavorites(userId);
    }

    public void addFavorite(Long userId, Long movieId) {
        profile(userId);
        if (movieId == null || movieMapper.selectById(movieId) == null) {
            throw new BusinessException("影片不存在");
        }
        movieMapper.addFavorite(userId, movieId);
    }

    public void removeFavorite(Long userId, Long movieId) {
        movieMapper.removeFavorite(userId, movieId);
    }

    private String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
