package com.cinema.service;

import com.cinema.common.BusinessException;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.util.UUID;

@Service
public class MoviePosterStorageService {
    private static final long MAX_IMAGE_SIZE = 5L * 1024 * 1024;
    private final Path posterDirectory = Paths.get("uploads", "posters").toAbsolutePath().normalize();

    public String store(MultipartFile file) throws IOException {
        if (file == null || file.isEmpty()) throw new BusinessException("请选择影片海报");
        if (file.getSize() > MAX_IMAGE_SIZE) throw new BusinessException("影片海报不能超过 5MB");

        String contentType = file.getContentType() == null ? "" : file.getContentType().toLowerCase();
        String extension = switch (contentType) {
            case "image/jpeg", "image/jpg" -> ".jpg";
            case "image/png" -> ".png";
            case "image/gif" -> ".gif";
            case "image/webp" -> ".webp";
            default -> throw new BusinessException("仅支持 JPG、PNG、GIF 或 WebP 图片");
        };

        Files.createDirectories(posterDirectory);
        String fileName = "poster-" + UUID.randomUUID() + extension;
        Path target = posterDirectory.resolve(fileName).normalize();
        if (!target.getParent().equals(posterDirectory)) throw new BusinessException("非法文件名");
        file.transferTo(target);
        return "/api/files/posters/" + fileName;
    }

    public Path find(String fileName) {
        if (fileName == null || !fileName.matches("poster-[0-9a-fA-F-]{36}\\.(jpg|png|gif|webp)")) return null;
        Path file = posterDirectory.resolve(fileName).normalize();
        if (!file.getParent().equals(posterDirectory) || !Files.exists(file)) return null;
        return file;
    }
}
