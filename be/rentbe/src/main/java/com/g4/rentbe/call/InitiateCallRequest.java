package com.g4.rentbe.call;

import jakarta.validation.constraints.NotNull;

public record InitiateCallRequest(@NotNull Long receiverId) {
}
