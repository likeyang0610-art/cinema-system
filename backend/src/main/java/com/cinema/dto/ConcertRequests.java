package com.cinema.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

public final class ConcertRequests {
    private ConcertRequests() { }
    public record Agency(String name, String licenseNo, String contactName, String contactPhone) { }
    public record Review(boolean approved, String note) { }
    public record Artist(String name, String introduction) { }
    public record Member(String username) { }
    public record Event(Long artistId, String title, String description, String posterUrl) { }
    public record Session(String city, String venue, LocalDateTime showTime,
                          LocalDateTime saleStart, LocalDateTime saleEnd, String status) { }
    public record Tier(String name, BigDecimal price, Integer capacity) { }
    public record Status(String status) { }
}
