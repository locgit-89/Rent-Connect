package com.g4.rentbe.search;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/search")
@RequiredArgsConstructor
public class AiSearchController {

    private final AiSearchService aiSearchService;
    private final CurrentUserProvider currentUserProvider;

    /** H10 - tim kiem bang AI, khong can dang nhap. */
    @PostMapping("/ai")
    public ApiResponse<AiSearchResponse> search(@Valid @RequestBody AiSearchRequest request) {
        return ApiResponse.ok(aiSearchService.search(request, currentUserProvider.getUserIdOrNull()));
    }
}
