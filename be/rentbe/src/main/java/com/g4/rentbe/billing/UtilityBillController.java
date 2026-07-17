package com.g4.rentbe.billing;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/contracts/{contractId}/utility-bills")
@RequiredArgsConstructor
public class UtilityBillController {

    private final UtilityBillService utilityBillService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public ApiResponse<List<UtilityBillResponse>> history(@PathVariable Long contractId) {
        return ApiResponse.ok(utilityBillService.history(contractId));
    }

    @PostMapping("/calculate")
    public ApiResponse<UtilityBillResponse> calculate(@PathVariable Long contractId,
                                                       @Valid @RequestBody CalculateBillRequest request) {
        return ApiResponse.ok(utilityBillService.calculate(currentUserProvider.getUserId(), contractId, request));
    }

    @PostMapping("/send")
    public ApiResponse<UtilityBillResponse> send(@PathVariable Long contractId,
                                                  @Valid @RequestBody SendBillRequest request) {
        return ApiResponse.ok(utilityBillService.send(currentUserProvider.getUserId(), contractId, request));
    }
}
