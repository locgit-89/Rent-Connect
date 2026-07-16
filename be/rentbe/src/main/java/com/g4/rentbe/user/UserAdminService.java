package com.g4.rentbe.user;

import com.g4.rentbe.admin.AuditLogService;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.contract.ContractRepository;
import com.g4.rentbe.contract.ContractResponse;
import com.g4.rentbe.message.SystemMessageService;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.room.RoomResponse;
import com.g4.rentbe.room.RoomService;
import com.g4.rentbe.verification.OwnerVerificationRepository;
import com.g4.rentbe.verification.OwnerVerificationResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/** A3/A7 (trang Admin web) - quan ly toan bo user: tim kiem, khoa/mo khoa, xoa, canh bao thu cong. */
@Service
@RequiredArgsConstructor
public class UserAdminService {

    private final UserRepository userRepository;
    private final RoomRepository roomRepository;
    private final RoomService roomService;
    private final ContractRepository contractRepository;
    private final SystemMessageService systemMessageService;
    private final AuditLogService auditLogService;
    private final OwnerVerificationRepository ownerVerificationRepository;

    @Transactional(readOnly = true)
    public List<UserResponse> search(String query) {
        String q = query == null ? "" : query.trim().toLowerCase();
        return userRepository.findAll().stream()
                .filter(u -> q.isEmpty()
                        || u.getName().toLowerCase().contains(q)
                        || u.getPhone().toLowerCase().contains(q))
                .map(UserResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public UserDetailResponse detail(Long userId) {
        User user = getUserOrThrow(userId);
        List<RoomResponse> ownedRooms = roomRepository.findByOwnerId(userId).stream()
                .map(r -> roomService.toResponse(r, null, null, null))
                .toList();
        List<ContractResponse> asTenant = contractRepository.findByTenantId(userId).stream()
                .map(ContractResponse::from)
                .toList();
        List<ContractResponse> asOwner = ownedRooms.isEmpty() ? List.of()
                : contractRepository.findAll().stream()
                        .filter(c -> c.getOwner().getId().equals(userId))
                        .map(ContractResponse::from)
                        .toList();
        // yeu cau 3 (2026-07-15) - ho so xac thuc chu nha (neu da tung nop).
        OwnerVerificationResponse ownerVerification = ownerVerificationRepository.findByUserId(userId)
                .map(OwnerVerificationResponse::from)
                .orElse(null);
        return new UserDetailResponse(user.getId(), user.getName(), user.getPhone(), user.getAvatarUrl(),
                user.isAdmin(), user.isLocked(), user.getCreatedAt(), ownedRooms, asTenant, asOwner,
                ownerVerification);
    }

    @Transactional
    public void lock(User admin, Long userId) {
        User target = getUserOrThrow(userId);
        requireNotSelf(admin, target, "khóa");
        target.setLocked(true);
        userRepository.save(target);
        auditLogService.log(admin, "KHOA_TAI_KHOAN", "USER", userId, null);
    }

    @Transactional
    public void unlock(User admin, Long userId) {
        User target = getUserOrThrow(userId);
        target.setLocked(false);
        userRepository.save(target);
        auditLogService.log(admin, "MO_KHOA_TAI_KHOAN", "USER", userId, null);
    }

    @Transactional
    public void delete(User admin, Long userId) {
        User target = getUserOrThrow(userId);
        requireNotSelf(admin, target, "xóa");
        userRepository.delete(target);
        auditLogService.log(admin, "XOA_TAI_KHOAN", "USER", userId, target.getName() + " - " + target.getPhone());
    }

    @Transactional
    public void warn(User admin, Long userId, String content) {
        User target = getUserOrThrow(userId);
        systemMessageService.send(null, target, null, content, null);
        auditLogService.log(admin, "CANH_BAO_THU_CONG", "USER", userId, content);
    }

    private void requireNotSelf(User admin, User target, String action) {
        if (admin.getId().equals(target.getId())) {
            throw ApiException.badRequest("Không thể tự " + action + " chính tài khoản admin đang đăng nhập");
        }
    }

    private User getUserOrThrow(Long userId) {
        return userRepository.findById(userId).orElseThrow(() -> ApiException.notFound("Không tìm thấy người dùng"));
    }
}
