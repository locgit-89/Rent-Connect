package com.g4.rentbe.contract;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequiredArgsConstructor
public class ContractController {

    private final ContractService contractService;
    private final ContractRenewalService contractRenewalService;
    private final CurrentUserProvider currentUserProvider;

    /** H33 - chu nha bat "Da cho thue". */
    @PostMapping("/api/rooms/{roomId}/contracts")
    public ApiResponse<ContractTempResponse> createRent(@PathVariable Long roomId,
                                                         @Valid @RequestBody CreateContractRequest request) {
        return ApiResponse.ok(contractService.createRent(currentUserProvider.getUserId(), roomId, request));
    }

    /** H37 - biet duoc hop dong dang hieu luc cua phong (de sua/tat cho thue). */
    @GetMapping("/api/rooms/{roomId}/active-contract")
    public ApiResponse<ContractResponse> activeContractOfRoom(@PathVariable Long roomId) {
        return ApiResponse.ok(contractService.getActiveContractOfRoom(currentUserProvider.getUserId(), roomId));
    }

    /** H16 - danh sach hop dong (dang/da thue) cua khach thue hien tai. */
    @GetMapping("/api/contracts/mine")
    public ApiResponse<List<ContractResponse>> mine() {
        return ApiResponse.ok(contractService.myTenantContracts(currentUserProvider.getUserId()));
    }

    @GetMapping("/api/contracts/{contractId}")
    public ApiResponse<ContractResponse> getContract(@PathVariable Long contractId) {
        return ApiResponse.ok(contractService.getContract(currentUserProvider.getUserId(), contractId));
    }

    /** Yeu cau 6 - H37 "Gia han hop dong" thu cong, chi duoc phep khi hop dong da het han. */
    @PostMapping("/api/contracts/{contractId}/renew")
    public ApiResponse<ContractTempResponse> renew(@PathVariable Long contractId,
                                                     @Valid @RequestBody RenewContractRequest request) {
        return ApiResponse.ok(contractRenewalService.renew(currentUserProvider.getUserId(), contractId, request));
    }

    /** H41 - tat "Da cho thue", cham dut hop dong. */
    @PostMapping("/api/contracts/{contractId}/end")
    public ApiResponse<ContractResponse> end(@PathVariable Long contractId) {
        return ApiResponse.ok(contractService.end(currentUserProvider.getUserId(), contractId));
    }

    /** H36B - danh sach yeu cau hop dong (CREATE) cua chu nha dang cho khach xac nhan. */
    @GetMapping("/api/contract-temps/mine")
    public ApiResponse<List<ContractTempResponse>> myPendingTemps() {
        return ApiResponse.ok(contractService.myPendingTemps(currentUserProvider.getUserId()));
    }

    @GetMapping("/api/contract-temps/{tempId}")
    public ApiResponse<ContractTempResponse> getTemp(@PathVariable Long tempId) {
        return ApiResponse.ok(contractService.getTemp(currentUserProvider.getUserId(), tempId));
    }

    /** Yeu cau 11 - chu nha bat dau sua lai hop dong dang "Cho xac nhan". */
    @PostMapping("/api/contract-temps/{tempId}/start-edit")
    public ApiResponse<ContractTempResponse> startEdit(@PathVariable Long tempId) {
        return ApiResponse.ok(contractService.startEdit(currentUserProvider.getUserId(), tempId));
    }

    /** Yeu cau 11 - chu nha luu lai sau khi sua. */
    @PostMapping("/api/contract-temps/{tempId}/save-edit")
    public ApiResponse<ContractTempResponse> saveEdit(@PathVariable Long tempId,
                                                        @Valid @RequestBody CreateContractRequest request) {
        return ApiResponse.ok(contractService.saveEdit(currentUserProvider.getUserId(), tempId, request));
    }

    /** Yeu cau 11 - chu nha thoat man hinh sua ma khong luu. */
    @PostMapping("/api/contract-temps/{tempId}/cancel-edit")
    public ApiResponse<Void> cancelEdit(@PathVariable Long tempId) {
        contractService.cancelEdit(currentUserProvider.getUserId(), tempId);
        return ApiResponse.ok("Đã hủy sửa", null);
    }

    /** H27A/H27B - khach thue xac nhan. */
    @PostMapping("/api/contract-temps/{tempId}/confirm")
    public ApiResponse<ContractResponse> confirm(@PathVariable Long tempId) {
        return ApiResponse.ok(contractService.confirmTemp(currentUserProvider.getUserId(), tempId));
    }

    /** H27A (khach huy) / H36B (chu nha tu huy). */
    @PostMapping("/api/contract-temps/{tempId}/cancel")
    public ApiResponse<Void> cancel(@PathVariable Long tempId) {
        contractService.cancelTemp(currentUserProvider.getUserId(), tempId);
        return ApiResponse.ok("Đã hủy yêu cầu hợp đồng", null);
    }
}
