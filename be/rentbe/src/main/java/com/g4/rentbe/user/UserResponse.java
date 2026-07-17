package com.g4.rentbe.user;

public record UserResponse(Long id, String name, String phone, String avatarUrl, boolean admin, boolean locked,
                            boolean ownerVerified) {

    public static UserResponse from(User user) {
        return new UserResponse(user.getId(), user.getName(), user.getPhone(), user.getAvatarUrl(),
                user.isAdmin(), user.isLocked(), user.isOwnerVerified());
    }
}
