package com.g4.rentbe.user;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** A3/A7 (trang Admin web) - quan ly toan bo user. */
@RestController
@RequestMapping("/api/admin/users")
@RequiredArgsConstructor
public class UserAdminController {

    private final UserAdminService userAdminService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public ApiResponse<List<UserResponse>> search(@RequestParam(required = false) String query) {
        return ApiResponse.ok(userAdminService.search(query));
    }

    @GetMapping("/{id}")
    public ApiResponse<UserDetailResponse> detail(@PathVariable Long id) {
        return ApiResponse.ok(userAdminService.detail(id));
    }

    @PostMapping("/{id}/lock")
    public ApiResponse<Void> lock(@PathVariable Long id) {
        userAdminService.lock(currentUserProvider.getUser(), id);
        return ApiResponse.ok("Đã khóa tài khoản", null);
    }

    @PostMapping("/{id}/unlock")
    public ApiResponse<Void> unlock(@PathVariable Long id) {
        userAdminService.unlock(currentUserProvider.getUser(), id);
        return ApiResponse.ok("Đã mở khóa tài khoản", null);
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        userAdminService.delete(currentUserProvider.getUser(), id);
        return ApiResponse.ok("Đã xóa tài khoản", null);
    }

    @PostMapping("/{id}/warn")
    public ApiResponse<Void> warn(@PathVariable Long id, @Valid @RequestBody WarnUserRequest request) {
        userAdminService.warn(currentUserProvider.getUser(), id, request.content());
        return ApiResponse.ok("Đã gửi cảnh báo", null);
    }
}
