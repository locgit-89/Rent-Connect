package com.g4.rentbe.address;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import com.g4.rentbe.user.User;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** H28B - danh sach dia chi cua chu nha, dung lam dropdown khi them phong o H28. */
@RestController
@RequestMapping("/api/addresses")
@RequiredArgsConstructor
public class AddressController {

    private final AddressService addressService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping("/mine")
    public ApiResponse<List<AddressResponse>> mine() {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok(addressService.myAddresses(me.getId()));
    }

    @PostMapping
    public ApiResponse<AddressResponse> create(@Valid @RequestBody AddressRequest request) {
        User me = currentUserProvider.getUser();
        return ApiResponse.ok("Đã thêm địa chỉ", addressService.create(me, request));
    }

    @PutMapping("/{id}")
    public ApiResponse<AddressResponse> update(@PathVariable Long id, @Valid @RequestBody AddressRequest request) {
        return ApiResponse.ok(
                "Đã cập nhật địa chỉ",
                addressService.update(currentUserProvider.getUserId(), id, request));
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        addressService.delete(currentUserProvider.getUserId(), id);
        return ApiResponse.ok("Đã xóa địa chỉ", null);
    }
}
