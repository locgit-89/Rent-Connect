package com.g4.rentbe.user;

import jakarta.validation.constraints.NotBlank;

/** A7 (trang Admin web) - admin tu soan noi dung canh bao gui truc tiep cho 1 user. */
public record WarnUserRequest(@NotBlank(message = "Nội dung cảnh báo không được để trống") String content) {
}
