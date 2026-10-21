package com.cinema.dto;

import lombok.Data;

@Data
public class ProfileUpdateRequest {
    private String realName;
    private String phone;
    private String email;
    private String gender;
    private Integer age;
    private String avatarUrl;
}
