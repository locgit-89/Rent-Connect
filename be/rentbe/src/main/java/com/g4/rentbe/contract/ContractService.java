package com.g4.rentbe.contract;

import com.g4.rentbe.billing.OwnerSettings;
import com.g4.rentbe.billing.OwnerSettingsService;
import com.g4.rentbe.common.NumberValidation;
import com.g4.rentbe.common.enums.ContractActionType;
import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.common.enums.NotificationType;
import com.g4.rentbe.common.enums.RoomStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.notification.NotificationService;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

/**
 * H33/H43 -> contracts_temp ("Table A") -> H27A/H27B xac nhan/huy -> contracts.
 * Xem quy tac day du o CLAUDE.md goc va be/rentbe/CLAUDE.md.
 */
@Service
@RequiredArgsConstructor
public class ContractService {

    private final ContractRepository contractRepository;
    private final ContractTempRepository contractTempRepository;
    private final RoomRepository roomRepository;
    private final UserRepository userRepository;
    private final NotificationService notificationService;
    private final OwnerSettingsService ownerSettingsService;

    /** H33 - chu nha bat "Da cho thue", tao yeu cau hop dong moi (cho khach xac nhan). */
    @Transactional
    public ContractTempResponse createRent(Long ownerId, Long roomId, CreateContractRequest request) {
        Room room = getRoomOrThrow(roomId);
        requireOwner(room, ownerId);
        if (room.getStatus() != RoomStatus.AVAILABLE) {
            throw ApiException.badRequest("Phòng phải ở trạng thái trống mới tạo được hợp đồng");
        }
        ensureNoPendingTemp(roomId);
        requireOwnerSettingsConfigured(ownerId);
        NumberValidation.requireNonNegativeIntegerIfPresent(request.electricityReading(), "Chỉ số điện");
        NumberValidation.requireNonNegativeIntegerIfPresent(request.waterReading(), "Chỉ số nước");

        User tenant = userRepository.findByPhone(request.tenantPhone())
                .orElseThrow(() -> ApiException.badRequest(
                        "Số điện thoại khách thuê chưa có tài khoản, yêu cầu khách đăng ký trước"));
        if (tenant.getId().equals(ownerId)) {
            throw ApiException.badRequest("Không thể tạo hợp đồng với chính mình");
        }

        ContractTemp temp = contractTempRepository.save(ContractTemp.builder()
                .room(room)
                .owner(room.getOwner())
                .tenant(tenant)
                .tenantName(request.tenantName())
                .tenantPhone(request.tenantPhone())
                .price(request.price())
                .deposit(request.deposit())
                .note(request.note())
                .electricityPrice(request.electricityPrice())
                .waterPrice(request.waterPrice())
                .lastElectricityReading(request.electricityReading() != null ? request.electricityReading() : BigDecimal.ZERO)
                .lastWaterReading(request.waterReading() != null ? request.waterReading() : BigDecimal.ZERO)
                .moveInDate(request.moveInDate())
                .durationMonths(request.durationMonths())
                .actionType(ContractActionType.CREATE)
                .build());

        room.setStatus(RoomStatus.PENDING_CONFIRMATION);
        roomRepository.save(room);

        notificationService.notifyContractEvent(tenant, room, null, temp.getId(), NotificationType.CONTRACT_NEW,
                "Hợp đồng thuê nhà mới",
                "Chủ nhà gửi hợp đồng thuê phòng \"" + room.getTitle() + "\", vui lòng xác nhận");

        return ContractTempResponse.from(temp);
    }

    /** H41/H37 - chu nha tat "Da cho thue", cham dut hop dong ngay, khong can khach xac nhan. */
    @Transactional
    public ContractResponse end(Long ownerId, Long contractId) {
        Contract contract = getContractOrThrow(contractId);
        requireOwner(contract.getRoom(), ownerId);
        if (contract.getStatus() != ContractStatus.ACTIVE) {
            throw ApiException.badRequest("Hợp đồng không còn hiệu lực");
        }

        contract.setStatus(ContractStatus.ENDED);
        contract.setEndedAt(Instant.now());
        contractRepository.save(contract);

        Room room = contract.getRoom();
        // yeu cau 6 (2026-07-15): neu admin da yeu cau vo hieu hoa vinh vien
        // phong nay trong luc con dang cho thue, doi den luc het hop dong
        // (o day) moi thuc su chuyen DISABLED thay vi tra ve AVAILABLE.
        if (room.isPendingDisable()) {
            room.setStatus(RoomStatus.DISABLED);
            room.setPendingDisable(false);
        } else {
            room.setStatus(RoomStatus.AVAILABLE);
        }
        roomRepository.save(room);

        notificationService.notifyContractEvent(contract.getTenant(), room, contract, null, NotificationType.CONTRACT_END,
                "Hợp đồng đã chấm dứt",
                "Hợp đồng thuê phòng \"" + room.getTitle() + "\" đã kết thúc");

        return ContractResponse.from(contract);
    }

    /** Yeu cau 11 - chu nha mo lai H33 de "Sua lai hop dong" dang cho xac nhan. */
    @Transactional
    public ContractTempResponse startEdit(Long ownerId, Long tempId) {
        ContractTemp temp = getTempOrThrow(tempId);
        if (!temp.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của yêu cầu hợp đồng này");
        }
        if (temp.getActionType() != ContractActionType.CREATE) {
            throw ApiException.badRequest("Chỉ yêu cầu hợp đồng mới mới sửa lại được");
        }
        temp.setUpdating(true);
        contractTempRepository.save(temp);
        return ContractTempResponse.from(temp);
    }

    /** Yeu cau 11 - chu nha luu lai sau khi sua, tiep tuc gui cho khach xac nhan. */
    @Transactional
    public ContractTempResponse saveEdit(Long ownerId, Long tempId, CreateContractRequest request) {
        ContractTemp temp = getTempOrThrow(tempId);
        if (!temp.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của yêu cầu hợp đồng này");
        }
        NumberValidation.requireNonNegativeIntegerIfPresent(request.electricityReading(), "Chỉ số điện");
        NumberValidation.requireNonNegativeIntegerIfPresent(request.waterReading(), "Chỉ số nước");
        temp.setTenantName(request.tenantName());
        temp.setTenantPhone(request.tenantPhone());
        temp.setPrice(request.price());
        temp.setDeposit(request.deposit());
        temp.setNote(request.note());
        temp.setElectricityPrice(request.electricityPrice());
        temp.setWaterPrice(request.waterPrice());
        if (request.electricityReading() != null) temp.setLastElectricityReading(request.electricityReading());
        if (request.waterReading() != null) temp.setLastWaterReading(request.waterReading());
        temp.setMoveInDate(request.moveInDate());
        temp.setDurationMonths(request.durationMonths());
        temp.setUpdating(false);
        contractTempRepository.save(temp);
        return ContractTempResponse.from(temp);
    }

    /** Yeu cau 11 - chu nha thoat man hinh sua ma khong luu, tra lai cho khach xac nhan binh thuong. */
    @Transactional
    public void cancelEdit(Long ownerId, Long tempId) {
        ContractTemp temp = getTempOrThrow(tempId);
        if (!temp.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của yêu cầu hợp đồng này");
        }
        temp.setUpdating(false);
        contractTempRepository.save(temp);
    }

    /** H27A/H27B - khach thue xac nhan yeu cau dang cho xu ly. */
    @Transactional
    public ContractResponse confirmTemp(Long actorId, Long tempId) {
        ContractTemp temp = getTempOrThrow(tempId);
        if (temp.getTenant() == null || !temp.getTenant().getId().equals(actorId)) {
            throw ApiException.forbidden("Chỉ khách thuê liên quan mới được xác nhận hợp đồng này");
        }
        // Yeu cau 11 - chan xac nhan trong luc chu nha dang sua lai hop dong.
        if (temp.isUpdating()) {
            throw ApiException.conflict("Chủ nhà đang cập nhật hợp đồng, vui lòng chờ");
        }

        Contract contract;
        if (temp.getActionType() == ContractActionType.CREATE) {
            contract = contractRepository.save(Contract.builder()
                    .room(temp.getRoom())
                    .owner(temp.getOwner())
                    .tenant(temp.getTenant())
                    .price(temp.getPrice())
                    .deposit(temp.getDeposit())
                    .note(temp.getNote())
                    .electricityPrice(temp.getElectricityPrice())
                    .waterPrice(temp.getWaterPrice())
                    .lastElectricityReading(temp.getLastElectricityReading())
                    .lastWaterReading(temp.getLastWaterReading())
                    .moveInDate(temp.getMoveInDate())
                    .durationMonths(temp.getDurationMonths())
                    .status(ContractStatus.ACTIVE)
                    .startedAt(Instant.now())
                    .build());
            Room room = temp.getRoom();
            room.setStatus(RoomStatus.RENTED);
            roomRepository.save(room);
            notificationService.linkContractToTempNotification(temp.getId(), contract);
        } else {
            contract = temp.getTargetContract();
            contract.setPrice(temp.getPrice());
            contract.setNote(temp.getNote());
            contractRepository.save(contract);
        }

        contractTempRepository.delete(temp);
        return ContractResponse.from(contract);
    }

    /** H27A (khach huy) hoac H36B (chu nha tu huy yeu cau chua duoc xac nhan). */
    @Transactional
    public void cancelTemp(Long actorId, Long tempId) {
        ContractTemp temp = getTempOrThrow(tempId);
        boolean isTenant = temp.getTenant() != null && temp.getTenant().getId().equals(actorId);
        boolean isOwner = temp.getOwner().getId().equals(actorId);
        if (!isTenant && !isOwner) {
            throw ApiException.forbidden("Bạn không có quyền hủy yêu cầu hợp đồng này");
        }

        if (temp.getActionType() == ContractActionType.CREATE) {
            Room room = temp.getRoom();
            room.setStatus(RoomStatus.AVAILABLE);
            roomRepository.save(room);
        }

        if (temp.getTenant() != null) {
            notificationService.deletePendingNotifications(temp.getRoom().getId(), temp.getTenant().getId(), temp.getId());
        }
        contractTempRepository.delete(temp);
    }

    /** Loi 1 - thieu @Transactional khien Hibernate dong session truoc khi
     * ContractTempResponse.from() doc lazy association (room/owner/tenant),
     * nem LazyInitializationException ("no session") -> H27B bao loi "Khong
     * tai duoc chi tiet hop dong" du du lieu hoan toan hop le. */
    @Transactional(readOnly = true)
    public ContractTempResponse getTemp(Long viewerId, Long tempId) {
        ContractTemp temp = getTempOrThrow(tempId);
        boolean isTenant = temp.getTenant() != null && temp.getTenant().getId().equals(viewerId);
        if (!temp.getOwner().getId().equals(viewerId) && !isTenant) {
            throw ApiException.forbidden("Bạn không có quyền xem yêu cầu hợp đồng này");
        }
        return ContractTempResponse.from(temp);
    }

    @Transactional(readOnly = true)
    public ContractResponse getContract(Long viewerId, Long contractId) {
        Contract contract = getContractOrThrow(contractId);
        if (!contract.getOwner().getId().equals(viewerId) && !contract.getTenant().getId().equals(viewerId)) {
            throw ApiException.forbidden("Bạn không có quyền xem hợp đồng này");
        }
        return ContractResponse.from(contract);
    }

    /** H37 - lay hop dong dang hieu luc cua 1 phong (de biet contractId ma sua/tat cho thue). Chi chu nha/khach lien quan duoc xem, tranh lo thong tin khach thue ra ngoai. */
    @Transactional(readOnly = true)
    public ContractResponse getActiveContractOfRoom(Long viewerId, Long roomId) {
        Contract contract = contractRepository.findByRoomIdAndStatus(roomId, ContractStatus.ACTIVE)
                .orElseThrow(() -> ApiException.notFound("Phòng này chưa có hợp đồng đang hiệu lực"));
        if (!contract.getOwner().getId().equals(viewerId) && !contract.getTenant().getId().equals(viewerId)) {
            throw ApiException.forbidden("Bạn không có quyền xem hợp đồng này");
        }
        return ContractResponse.from(contract);
    }

    /** H36B - danh sach yeu cau hop dong (CREATE) dang cho khach xac nhan cua 1 chu nha. */
    @Transactional(readOnly = true)
    public List<ContractTempResponse> myPendingTemps(Long ownerId) {
        return contractTempRepository.findByOwnerId(ownerId).stream().map(ContractTempResponse::from).toList();
    }

    /** H16 - danh sach phong ma user da/dang thue. */
    @Transactional(readOnly = true)
    public List<ContractResponse> myTenantContracts(Long tenantId) {
        return contractRepository.findByTenantId(tenantId).stream().map(ContractResponse::from).toList();
    }

    /** A8 (trang Admin web) - toan bo hop dong tren he thong, khong gioi han theo nguoi xem. */
    @Transactional(readOnly = true)
    public List<ContractResponse> adminSearch(ContractStatus status, String query) {
        String q = query == null ? "" : query.trim().toLowerCase();
        List<Contract> candidates = status != null ? contractRepository.findByStatus(status) : contractRepository.findAll();
        return candidates.stream()
                .filter(c -> q.isEmpty()
                        || c.getRoom().getTitle().toLowerCase().contains(q)
                        || c.getTenant().getName().toLowerCase().contains(q)
                        || c.getOwner().getName().toLowerCase().contains(q))
                .map(ContractResponse::from)
                .toList();
    }

    private void ensureNoPendingTemp(Long roomId) {
        if (contractTempRepository.findByRoomId(roomId).isPresent()) {
            throw ApiException.conflict("Phòng này đang có một yêu cầu hợp đồng chờ xử lý");
        }
    }

    /**
     * Loi 6 - chan tao hop dong neu chu nha chua cau hinh gia dien/nuoc o H40.
     * getOrCreate() tu sinh 1 dong mac dinh gia 0d neu chua tung luu - gia 0d
     * khong co y nghia thuc te nen dung lam tin hieu "chua cau hinh" ma khong
     * can them cot rieng.
     */
    private void requireOwnerSettingsConfigured(Long ownerId) {
        OwnerSettings settings = ownerSettingsService.getOrCreate(ownerId);
        if (settings.getElectricityPrice().compareTo(BigDecimal.ZERO) <= 0
                || settings.getWaterPrice().compareTo(BigDecimal.ZERO) <= 0) {
            throw ApiException.badRequest(
                    "Vui lòng hoàn thành thông tin kỹ thuật (giá điện/nước) ở trang Quản lý trước khi tạo hợp đồng");
        }
    }

    private void requireOwner(Room room, Long ownerId) {
        if (!room.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của phòng này");
        }
    }

    private Room getRoomOrThrow(Long roomId) {
        return roomRepository.findById(roomId).orElseThrow(() -> ApiException.notFound("Không tìm thấy phòng"));
    }

    private Contract getContractOrThrow(Long contractId) {
        return contractRepository.findById(contractId).orElseThrow(() -> ApiException.notFound("Không tìm thấy hợp đồng"));
    }

    private ContractTemp getTempOrThrow(Long tempId) {
        return contractTempRepository.findById(tempId)
                .orElseThrow(() -> ApiException.notFound("Yêu cầu hợp đồng này không còn tồn tại (có thể đã được xử lý)"));
    }
}
