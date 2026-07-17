package com.g4.rentbe.user;

import com.g4.rentbe.common.exception.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class UserService {

    private final UserRepository userRepository;

    public User getById(Long id) {
        return userRepository.findById(id)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy user"));
    }

    public User updateProfile(Long userId, UpdateProfileRequest request) {
        User user = getById(userId);
        user.setName(request.name());
        if (request.avatarUrl() != null && !request.avatarUrl().isBlank()) {
            user.setAvatarUrl(request.avatarUrl());
        }
        return userRepository.save(user);
    }
}
