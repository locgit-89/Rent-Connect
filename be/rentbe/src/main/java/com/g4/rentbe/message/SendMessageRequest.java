package com.g4.rentbe.message;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record SendMessageRequest(@NotNull Long receiverId, @NotBlank(message = "Noi dung khong duoc de trong") String content) {
}
