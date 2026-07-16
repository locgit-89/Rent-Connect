package com.g4.rentbe.auth;

import jakarta.validation.constraints.NotBlank;

public record ResendOtpRequest(
        @NotBlank(message = "Thiếu pending token") String pendingToken
) {
}
