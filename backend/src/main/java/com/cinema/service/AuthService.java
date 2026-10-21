package com.cinema.service;

import com.baomidou.mybatisplus.core.conditions.query.QueryWrapper;
import com.cinema.common.BusinessException;
import com.cinema.dto.LoginRequest;
import com.cinema.dto.RegisterRequest;
import com.cinema.entity.User;
import com.cinema.mapper.UserMapper;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.Instant;
import java.util.Base64;

@Service
public class AuthService {

    private final UserMapper userMapper;
    private final byte[] tokenSecret;
    private static final long TOKEN_TTL_SECONDS = 7 * 24 * 60 * 60;

    public AuthService(UserMapper userMapper,
                       @Value("${app.auth.secret:cinema-system-course-design-2026}") String tokenSecret) {
        this.userMapper = userMapper;
        this.tokenSecret = tokenSecret.getBytes(StandardCharsets.UTF_8);
    }

    public User register(RegisterRequest req) {
        Long count = userMapper.selectCount(new QueryWrapper<User>().eq("username", req.getUsername()));
        if (count != null && count > 0) {
            throw new BusinessException("用户名已存在");
        }
        User u = new User();
        u.setUsername(req.getUsername());
        u.setPassword(req.getPassword()); // 演示项目：明文存储
        u.setRealName(req.getRealName());
        u.setPhone(req.getPhone());
        u.setEmail(req.getEmail());
        u.setBalance(new java.math.BigDecimal("100"));
        u.setPoints(0);
        u.setStatus(1);
        u.setRole("user");
        userMapper.insert(u);
        u.setPassword(null);
        return u;
    }

    public String login(LoginRequest req) {
        User u = userMapper.selectOne(new QueryWrapper<User>().eq("username", req.getUsername()));
        if (u == null || !u.getPassword().equals(req.getPassword())) {
            throw new BusinessException("用户名或密码错误");
        }
        if (u.getStatus() != null && u.getStatus() == 0) {
            throw new BusinessException("账号已被禁用");
        }
        String wantRole = (req.getRole() == null || req.getRole().isBlank()) ? "user" : req.getRole().trim();
        String actualRole = (u.getRole() == null || u.getRole().isBlank()) ? "user" : u.getRole();
        if (!actualRole.equals(wantRole)) {
            if ("admin".equals(wantRole)) {
                throw new BusinessException("该账号不是管理员，请使用用户登录");
            }
            throw new BusinessException("该账号是管理员，请使用管理员登录");
        }
        return createToken(u.getId());
    }

    public Long getUserId(String token) {
        if (token == null || token.isBlank()) return null;
        try {
            String[] parts = token.split("\\.", 2);
            if (parts.length != 2) return null;
            byte[] expected = sign(parts[0]);
            byte[] actual = Base64.getUrlDecoder().decode(parts[1]);
            if (!MessageDigest.isEqual(expected, actual)) return null;

            String payload = new String(Base64.getUrlDecoder().decode(parts[0]), StandardCharsets.UTF_8);
            String[] values = payload.split(":", 2);
            if (values.length != 2) return null;
            long issuedAt = Long.parseLong(values[1]);
            long now = Instant.now().getEpochSecond();
            if (issuedAt > now + 300 || now - issuedAt > TOKEN_TTL_SECONDS) return null;
            return Long.parseLong(values[0]);
        } catch (Exception ignored) {
            return null;
        }
    }

    public User getUser(String token) {
        Long id = getUserId(token);
        if (id == null) return null;
        User u = userMapper.selectById(id);
        if (u != null) u.setPassword(null);
        return u;
    }

    private String createToken(Long userId) {
        String payload = userId + ":" + Instant.now().getEpochSecond();
        String encodedPayload = Base64.getUrlEncoder().withoutPadding()
                .encodeToString(payload.getBytes(StandardCharsets.UTF_8));
        String signature = Base64.getUrlEncoder().withoutPadding().encodeToString(sign(encodedPayload));
        return encodedPayload + "." + signature;
    }

    private byte[] sign(String value) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(tokenSecret, "HmacSHA256"));
            return mac.doFinal(value.getBytes(StandardCharsets.UTF_8));
        } catch (Exception e) {
            throw new IllegalStateException("无法生成登录令牌", e);
        }
    }
}
