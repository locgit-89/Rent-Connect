package com.g4.rentbe.common;

import com.g4.rentbe.common.exception.ApiException;

import java.math.BigDecimal;

/**
 * Loi 1 (2026-07-16) - kiem tra dung chung cho cac truong "so nguyen khong
 * am" (chi so dien/nuoc...) o nhieu noi (UtilityBillService, ContractService,
 * ContractRenewalService) - @PositiveOrZero tren request DTO da chan duoc so
 * am, ham nay chi con kiem tra "khong co phan thap phan".
 */
public final class NumberValidation {

    private NumberValidation() {
    }

    /** Bo qua neu null (truong tuy chon) - chi kiem tra khi co gia tri. */
    public static void requireNonNegativeIntegerIfPresent(BigDecimal value, String fieldName) {
        if (value == null) return;
        if (value.signum() < 0) {
            throw ApiException.badRequest(fieldName + " phải là số không âm");
        }
        if (value.stripTrailingZeros().scale() > 0) {
            throw ApiException.badRequest(fieldName + " phải là số nguyên");
        }
    }
}
