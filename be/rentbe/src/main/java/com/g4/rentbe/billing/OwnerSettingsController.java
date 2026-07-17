package com.g4.rentbe.billing;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/owner-settings")
@RequiredArgsConstructor
public class OwnerSettingsController {

    private final OwnerSettingsService ownerSettingsService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping("/mine")
    public ApiResponse<OwnerSettingsResponse> mine() {
        return ApiResponse.ok(OwnerSettingsResponse.from(ownerSettingsService.getOrCreate(currentUserProvider.getUserId())));
    }

    @PutMapping("/mine")
    public ApiResponse<OwnerSettingsResponse> update(@Valid @RequestBody OwnerSettingsRequest request) {
        OwnerSettings settings = ownerSettingsService.update(currentUserProvider.getUserId(), request);
        return ApiResponse.ok("Cập nhật thành công", OwnerSettingsResponse.from(settings));
    }
}
