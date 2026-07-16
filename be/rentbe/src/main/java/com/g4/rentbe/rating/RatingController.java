package com.g4.rentbe.rating;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/rooms/{roomId}/rating")
@RequiredArgsConstructor
public class RatingController {

    private final RatingService ratingService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public ApiResponse<RatingSummary> summary(@PathVariable Long roomId) {
        return ApiResponse.ok(ratingService.summary(roomId, currentUserProvider.getUserIdOrNull()));
    }

    @PostMapping
    public ApiResponse<RatingSummary> rate(@PathVariable Long roomId, @Valid @RequestBody RatingRequest request) {
        return ApiResponse.ok(ratingService.rate(currentUserProvider.getUserId(), roomId, request.stars()));
    }
}
