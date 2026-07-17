package com.g4.rentbe.user;

import jakarta.validation.constraints.NotBlank;

/** H9 - sua ten va/hoac avatar. avatarUrl null nghia la giu nguyen avatar cu. */
public record UpdateProfileRequest(
        @NotBlank(message = "Tên không được để trống") String name,
        String avatarUrl
) {
}
