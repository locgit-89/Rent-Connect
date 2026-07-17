package com.g4.rentbe.admin;

import java.math.BigDecimal;

/** A2 (Dashboard Admin) - so lieu thong ke tong quan toan he thong. */
public record AdminStatsResponse(
        long totalUsers,
        long totalOwners,
        long totalTenants,
        long roomsAvailable,
        long roomsPendingConfirmation,
        long roomsRented,
        long activeContracts,
        long pendingRoomReports,
        long pendingCommentReports,
        long pendingReportsTotal,
        BigDecimal estimatedRevenue,
        // yeu cau 1/2/3 (2026-07-15) - so lieu cho phan "quan ly" moi tren Dashboard.
        long ownerVerificationsPending,
        long ownerVerificationsVerified,
        long ownerVerificationsRejected,
        long roomsPendingAiReview,
        long roomsPendingAdminReview
) {
}
