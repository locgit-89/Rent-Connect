package com.g4.rentbe.security;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.user.User;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;

@Component
public class CurrentUserProvider {

    public User getUser() {
        Object principal = SecurityContextHolder.getContext().getAuthentication() == null
                ? null
                : SecurityContextHolder.getContext().getAuthentication().getPrincipal();
        if (!(principal instanceof User user)) {
            throw ApiException.unauthorized("Bạn cần đăng nhập để thực hiện hành động này");
        }
        return user;
    }

    public Long getUserId() {
        return getUser().getId();
    }

    /** Dung cho endpoint public (vd xem phong H2/H10) van muon biet user co dang nhap hay khong, khong bat buoc. */
    public Long getUserIdOrNull() {
        Object principal = SecurityContextHolder.getContext().getAuthentication() == null
                ? null
                : SecurityContextHolder.getContext().getAuthentication().getPrincipal();
        return principal instanceof User user ? user.getId() : null;
    }
}
