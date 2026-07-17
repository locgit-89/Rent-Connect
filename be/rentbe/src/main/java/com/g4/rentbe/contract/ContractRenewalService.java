package com.g4.rentbe.contract;

import com.g4.rentbe.common.NumberValidation;
import com.g4.rentbe.common.enums.ContractActionType;
import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.common.enums.NotificationType;
import com.g4.rentbe.common.enums.RoomStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.notification.NotificationService;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;

/**
 * Yeu cau 6 (2026-07-13) - "Gia han hop dong" thu cong o H37, thay the hoan
 * toan co che tu dong cu (ContractRenewalScheduler da bi xoa). Chu nha chi
 * duoc gia han khi hop dong da het han (tinh theo moveInDate + durationMonths),
 * va nguoi thue luon giu nguyen tu hop dong cu - chi gia/coc/ghi
 * chu/dien/nuoc/ngay vao o/so thang la co the sua qua man hinh H33 mo lai.
 */
@Service
@RequiredArgsConstructor
public class ContractRenewalService {

    private final ContractRepository contractRepository;
    private final ContractTempRepository contractTempRepository;
    private final RoomRepository roomRepository;
    private final NotificationService notificationService;

    @Transactional
    public ContractTempResponse renew(Long ownerId, Long contractId, RenewContractRequest request) {
        Contract contract = contractRepository.findById(contractId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy hợp đồng"));
        if (!contract.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của phòng này");
        }
        if (contract.getStatus() != ContractStatus.ACTIVE) {
            throw ApiException.badRequest("Hợp đồng không còn hiệu lực");
        }
        if (contract.getDurationMonths() == null) {
            throw ApiException.badRequest("Hợp đồng này không có thời hạn để gia hạn");
        }
        LocalDate endDate = contract.getMoveInDate().plusMonths(contract.getDurationMonths());
        if (endDate.isAfter(LocalDate.now())) {
            throw ApiException.badRequest("Hợp đồng chưa đến ngày hết hạn");
        }
        if (contractTempRepository.findByRoomId(contract.getRoom().getId()).isPresent()) {
            throw ApiException.conflict("Phòng này đang có một yêu cầu hợp đồng chờ xử lý");
        }
        NumberValidation.requireNonNegativeIntegerIfPresent(request.electricityReading(), "Chỉ số điện");
        NumberValidation.requireNonNegativeIntegerIfPresent(request.waterReading(), "Chỉ số nước");

        contract.setStatus(ContractStatus.ENDED);
        contract.setEndedAt(Instant.now());
        contractRepository.save(contract);

        Room room = contract.getRoom();
        room.setStatus(RoomStatus.PENDING_CONFIRMATION);
        roomRepository.save(room);

        ContractTemp temp = contractTempRepository.save(ContractTemp.builder()
                .room(room)
                .owner(contract.getOwner())
                .tenant(contract.getTenant())
                .tenantName(contract.getTenant().getName())
                .tenantPhone(contract.getTenant().getPhone())
                .price(request.price())
                .deposit(request.deposit())
                .note(request.note())
                .electricityPrice(request.electricityPrice())
                .waterPrice(request.waterPrice())
                .lastElectricityReading(request.electricityReading() != null
                        ? request.electricityReading() : contract.getLastElectricityReading())
                .lastWaterReading(request.waterReading() != null
                        ? request.waterReading() : contract.getLastWaterReading())
                .moveInDate(request.moveInDate())
                .durationMonths(request.durationMonths())
                .actionType(ContractActionType.CREATE)
                .build());

        notificationService.notifyContractEvent(contract.getTenant(), room, null, temp.getId(),
                NotificationType.CONTRACT_NEW,
                "Gia hạn hợp đồng thuê nhà",
                "Chủ nhà gửi yêu cầu gia hạn hợp đồng thuê phòng \"" + room.getTitle() + "\", vui lòng xác nhận");

        return ContractTempResponse.from(temp);
    }
}
