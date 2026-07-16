package com.g4.rentbe.user;

import com.g4.rentbe.contract.ContractResponse;
import com.g4.rentbe.room.RoomResponse;
import com.g4.rentbe.verification.OwnerVerificationResponse;

import java.time.Instant;
import java.util.List;

/** A3 (trang Admin web) - chi tiet 1 user: phong so huu (neu la chu nha) va hop dong lien quan. */
public record UserDetailResponse(
        Long id, String name, String phone, String avatarUrl, boolean admin, boolean locked, Instant createdAt,
        List<RoomResponse> ownedRooms,
        List<ContractResponse> contractsAsTenant,
        List<ContractResponse> contractsAsOwner,
        // yeu cau 3 (2026-07-15) - ho so xac thuc chu nha (neu da tung nop), hien
        // thi phia tren muc "Owner role" trong popup chi tiet user cua Admin.
        OwnerVerificationResponse ownerVerification
) {
}
