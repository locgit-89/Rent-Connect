package com.g4.rentbe.auth;

import com.g4.rentbe.user.UserResponse;

public record AuthResponse(String token, UserResponse user) {
}
