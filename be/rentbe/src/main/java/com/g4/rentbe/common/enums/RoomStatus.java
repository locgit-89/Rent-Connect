package com.g4.rentbe.common.enums;

/**
 * yeu cau 1/2/3/6 (2026-07-15) them 4 trang thai moi cho quy trinh kiem
 * duyet phong - xem ghi chu day du trong db/dulieu.sql:
 * PENDING_REVIEW (cho AI duyet - yeu cau 2), HIDDEN_BY_ADMIN/
 * PENDING_ADMIN_REVIEW (admin an tam roi cho duyet lai - yeu cau 3),
 * DISABLED (vo hieu hoa vinh vien - yeu cau 6).
 */
public enum RoomStatus {
    AVAILABLE,
    PENDING_CONFIRMATION,
    RENTED,
    PENDING_REVIEW,
    HIDDEN_BY_ADMIN,
    PENDING_ADMIN_REVIEW,
    DISABLED
}
