package com.cinema.controller;

import com.cinema.common.BusinessException;
import com.cinema.common.Result;
import com.cinema.service.AuthService;
import com.cinema.service.MoviePosterStorageService;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.Map;
import java.util.concurrent.TimeUnit;

@RestController
@RequestMapping("/api/files")
public class FileController {
    private static final long MAX_IMAGE_SIZE = 5L * 1024 * 1024;
    private final Path avatarDirectory = Paths.get("uploads", "avatars").toAbsolutePath().normalize();
    private final AuthService authService;
    private final MoviePosterStorageService moviePosterStorageService;

    public FileController(AuthService authService, MoviePosterStorageService moviePosterStorageService) {
        this.authService = authService;
        this.moviePosterStorageService = moviePosterStorageService;
    }

    @PostMapping(value = "/avatars", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public Result<Map<String, String>> uploadAvatar(
            @RequestHeader(value = "Authorization", required = false) String token,
            @RequestParam("file") MultipartFile file) throws IOException {
        Long userId = requireLogin(token);
        if (file == null || file.isEmpty()) throw new BusinessException("请选择头像图片");
        if (file.getSize() > MAX_IMAGE_SIZE) throw new BusinessException("头像图片不能超过 5MB");
        String contentType = file.getContentType() == null ? "" : file.getContentType().toLowerCase();
        String extension = switch (contentType) {
            case "image/jpeg", "image/jpg" -> ".jpg";
            case "image/png" -> ".png";
            case "image/gif" -> ".gif";
            case "image/webp" -> ".webp";
            default -> throw new BusinessException("仅支持 JPG、PNG、GIF 或 WebP 图片");
        };
        Files.createDirectories(avatarDirectory);
        for (String oldExtension : new String[]{".jpg", ".png", ".gif", ".webp"}) {
            Files.deleteIfExists(avatarDirectory.resolve("user-" + userId + oldExtension));
        }
        String fileName = "user-" + userId + extension;
        Path target = avatarDirectory.resolve(fileName).normalize();
        if (!target.getParent().equals(avatarDirectory)) throw new BusinessException("非法文件名");
        file.transferTo(target);
        // 文件名按用户固定，查询参数用作缓存版本号，
        // 避免更换同扩展名头像后浏览器继续显示 30 天缓存中的旧图。
        return Result.ok(Map.of("url", "/api/files/avatars/" + fileName + "?v=" + System.currentTimeMillis()));
    }

    @GetMapping("/avatars/{fileName}")
    public ResponseEntity<byte[]> avatar(@PathVariable String fileName) throws IOException {
        if (!fileName.matches("user-[0-9]+\\.(jpg|png|gif|webp)")) return ResponseEntity.notFound().build();
        Path file = avatarDirectory.resolve(fileName).normalize();
        if (!file.getParent().equals(avatarDirectory) || !Files.exists(file)) return ResponseEntity.notFound().build();
        String type = Files.probeContentType(file);
        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(type == null ? "image/jpeg" : type))
                .cacheControl(CacheControl.maxAge(30, TimeUnit.DAYS).cachePublic())
                .body(Files.readAllBytes(file));
    }

    @GetMapping("/posters/{fileName}")
    public ResponseEntity<byte[]> poster(@PathVariable String fileName) throws IOException {
        Path file = moviePosterStorageService.find(fileName);
        if (file == null) return ResponseEntity.notFound().build();
        String type = Files.probeContentType(file);
        return ResponseEntity.ok()
                .contentType(MediaType.parseMediaType(type == null ? "image/jpeg" : type))
                .cacheControl(CacheControl.maxAge(30, TimeUnit.DAYS).cachePublic())
                .body(Files.readAllBytes(file));
    }

    @DeleteMapping("/avatars/current")
    public Result<Void> removeAvatar(@RequestHeader(value = "Authorization", required = false) String token) throws IOException {
        Long userId = requireLogin(token);
        Files.createDirectories(avatarDirectory);
        for (String extension : new String[]{".jpg", ".png", ".gif", ".webp"}) {
            Files.deleteIfExists(avatarDirectory.resolve("user-" + userId + extension));
        }
        return Result.ok();
    }

    private Long requireLogin(String token) {
        if (token != null && token.startsWith("Bearer ")) token = token.substring(7);
        Long userId = authService.getUserId(token);
        if (userId == null) throw new BusinessException(401, "请先登录");
        return userId;
    }
}
