package com.g4.rentbe.report;

import jakarta.validation.constraints.NotBlank;

public record RoomAppealRequest(@NotBlank String content, String imageUrl) {
}
