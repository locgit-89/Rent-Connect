package com.g4.rentbe.message;

import jakarta.validation.constraints.NotBlank;

/** H46 - chu nha nhan tin cho tat ca khach dang thue. */
public record BroadcastRequest(@NotBlank(message = "Noi dung khong duoc de trong") String content) {
}
