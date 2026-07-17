package com.g4.rentbe.contract;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.common.enums.ContractStatus;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** A8 (trang Admin web) - xem toan bo hop dong, dung ho tro giai quyet tranh chap chu nha/khach thue. */
@RestController
@RequestMapping("/api/admin/contracts")
@RequiredArgsConstructor
public class ContractAdminController {

    private final ContractService contractService;

    @GetMapping
    public ApiResponse<List<ContractResponse>> search(@RequestParam(required = false) ContractStatus status,
                                                       @RequestParam(required = false) String query) {
        return ApiResponse.ok(contractService.adminSearch(status, query));
    }
}
