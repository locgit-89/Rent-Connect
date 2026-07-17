package com.g4.rentbe.billing;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

/** yeu cau 7 (2026-07-15) - anh hoa don kem theo la tuy chon (khong bat buoc). */
public record SendBillRequest(@NotNull @Min(1) @Max(12) Short month, @NotNull Short year, String receiptImageUrl) {
}
