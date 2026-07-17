package com.g4.rentbe.billing;

import com.g4.rentbe.common.NumberValidation;
import com.g4.rentbe.common.PriceFormatter;
import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.contract.Contract;
import com.g4.rentbe.contract.ContractRepository;
import com.g4.rentbe.message.SystemMessageService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.List;

/** H37/H42 - chu nha nhap chi so dien nuoc, tinh tien, gui thong bao tu dong cho khach. */
@Service
@RequiredArgsConstructor
public class UtilityBillService {

    private final UtilityBillRepository utilityBillRepository;
    private final ContractRepository contractRepository;
    private final OwnerSettingsService ownerSettingsService;
    private final SystemMessageService systemMessageService;

    /** H42 nut "Tinh". */
    @Transactional
    public UtilityBillResponse calculate(Long ownerId, Long contractId, CalculateBillRequest request) {
        Contract contract = getActiveOwnedContract(ownerId, contractId);
        OwnerSettings settings = ownerSettingsService.getOrCreate(ownerId);

        // Loi 1 (2026-07-16) - @PositiveOrZero tren request chi chan duoc so am;
        // "phai la so nguyen" va "so moi >= so cu" la logic nghiep vu, kiem tra
        // o day truoc khi tinh/luu.
        NumberValidation.requireNonNegativeIntegerIfPresent(request.electricityOld(), "Chỉ số điện cũ");
        NumberValidation.requireNonNegativeIntegerIfPresent(request.electricityNew(), "Chỉ số điện mới");
        NumberValidation.requireNonNegativeIntegerIfPresent(request.waterOld(), "Chỉ số nước cũ");
        NumberValidation.requireNonNegativeIntegerIfPresent(request.waterNew(), "Chỉ số nước mới");
        if (request.electricityNew().compareTo(request.electricityOld()) < 0) {
            throw ApiException.badRequest("Chỉ số điện mới phải lớn hơn hoặc bằng chỉ số cũ");
        }
        if (request.waterNew().compareTo(request.waterOld()) < 0) {
            throw ApiException.badRequest("Chỉ số nước mới phải lớn hơn hoặc bằng chỉ số cũ");
        }

        // Yeu cau 7 - don gia rieng cho hop dong nay (nhap o H33) ghi de gia
        // mac dinh cua chu nha o H40 khi co.
        BigDecimal electricityPrice = contract.getElectricityPrice() != null
                ? contract.getElectricityPrice() : settings.getElectricityPrice();
        BigDecimal waterPrice = contract.getWaterPrice() != null
                ? contract.getWaterPrice() : settings.getWaterPrice();

        UtilityBill bill = utilityBillRepository
                .findByContractIdAndMonthAndYear(contractId, request.month(), request.year())
                .orElseGet(() -> UtilityBill.builder()
                        .contract(contract)
                        .month(request.month())
                        .year(request.year())
                        .build());

        bill.setElectricityOld(request.electricityOld());
        bill.setElectricityNew(request.electricityNew());
        bill.setWaterOld(request.waterOld());
        bill.setWaterNew(request.waterNew());
        bill.setElectricityPrice(electricityPrice);
        bill.setWaterPrice(waterPrice);

        BigDecimal rentCharge = computeRentCharge(contract, request.month(), request.year());
        bill.setRentPrice(rentCharge);

        BigDecimal electricityUsage = request.electricityNew().subtract(request.electricityOld());
        BigDecimal waterUsage = request.waterNew().subtract(request.waterOld());
        BigDecimal total = rentCharge
                .add(electricityUsage.multiply(electricityPrice))
                .add(waterUsage.multiply(waterPrice));
        bill.setTotalAmount(total.setScale(0, RoundingMode.HALF_UP));

        return UtilityBillResponse.from(utilityBillRepository.save(bill));
    }

    /**
     * Yeu cau 7 - thang dau tien cua hop dong (chua tung co hoa don thang
     * nao khac) va thang/nam dang tinh trung voi thang/nam cua ngay vao o ->
     * chi tinh tien phong theo so ngay o thuc te trong thang, khong tinh
     * nguyen thang. Cac truong hop khac dung nguyen gia thue.
     * Vi du da chot: vao o 20/6 (thang 6 co 30 ngay) -> tinh (30-20+1)=11
     * ngay / 30 x gia thue.
     */
    private BigDecimal computeRentCharge(Contract contract, short month, short year) {
        java.time.LocalDate moveIn = contract.getMoveInDate();
        boolean isMoveInMonth = moveIn.getMonthValue() == month && moveIn.getYear() == year;
        boolean isFirstBillEver = !utilityBillRepository.existsByContractIdAndMonthAndYearNot(
                contract.getId(), month, year);

        if (isFirstBillEver && isMoveInMonth) {
            int daysInMonth = moveIn.lengthOfMonth();
            int daysStayed = daysInMonth - moveIn.getDayOfMonth() + 1;
            return contract.getPrice()
                    .multiply(BigDecimal.valueOf(daysStayed))
                    .divide(BigDecimal.valueOf(daysInMonth), 10, RoundingMode.HALF_UP)
                    .setScale(0, RoundingMode.HALF_UP);
        }
        return contract.getPrice();
    }

    /** H42 nut "Gui cho khach" - bat buoc phai Tinh truoc. */
    @Transactional
    public UtilityBillResponse send(Long ownerId, Long contractId, SendBillRequest request) {
        Contract contract = getActiveOwnedContract(ownerId, contractId);
        UtilityBill bill = utilityBillRepository
                .findByContractIdAndMonthAndYear(contractId, request.month(), request.year())
                .orElseThrow(() -> ApiException.badRequest("Phải bấm nút Tính trước khi gửi"));

        bill.setSentAt(Instant.now());
        bill.setReceiptImageUrl(request.receiptImageUrl());
        utilityBillRepository.save(bill);

        // yeu cau 8 (2026-07-15) - "so moi" thang nay tro thanh "so cu" cho
        // lan gui thong bao tiep theo, chuyen vao hop dong de man hinh nhap
        // lieu ky sau tu dong lay lai (khong bat chu nha nho/nhap lai).
        contract.setLastElectricityReading(bill.getElectricityNew());
        contract.setLastWaterReading(bill.getWaterNew());
        contractRepository.save(contract);

        // Yeu cau 8 - tin nhan phai co du chi tiet: tong tien, tien dien da
        // dung, tien nuoc da dung.
        BigDecimal electricityUsage = bill.getElectricityNew().subtract(bill.getElectricityOld());
        BigDecimal waterUsage = bill.getWaterNew().subtract(bill.getWaterOld());
        BigDecimal electricityCost = electricityUsage.multiply(bill.getElectricityPrice());
        BigDecimal waterCost = waterUsage.multiply(bill.getWaterPrice());

        String content = "Tiền nhà tháng " + request.month() + " năm " + request.year() + ":\n"
                + "- Tiền phòng: " + PriceFormatter.toShortLabel(bill.getRentPrice()) + "\n"
                + "- Tiền điện đã sử dụng: " + PriceFormatter.toShortLabel(electricityCost.setScale(0, RoundingMode.HALF_UP))
                + " (" + electricityUsage + " x " + bill.getElectricityPrice() + "đ)\n"
                + "- Tiền nước đã sử dụng: " + PriceFormatter.toShortLabel(waterCost.setScale(0, RoundingMode.HALF_UP))
                + " (" + waterUsage + " x " + bill.getWaterPrice() + "đ)\n"
                + "- Tổng cộng: " + PriceFormatter.toShortLabel(bill.getTotalAmount());
        // Yeu cau 1 (2026-07-16) - sua loi khach khong nhan duoc anh hoa don:
        // truoc day chi gui text, anh chi luu rieng o UtilityBill.receiptImageUrl
        // ma khong co cho nao hien no cho khach xem. Gio dinh kem thang vao tin
        // nhan he thong.
        systemMessageService.send(contract.getOwner(), contract.getTenant(), contract.getRoom(), content, null,
                bill.getReceiptImageUrl());

        return UtilityBillResponse.from(bill);
    }

    public List<UtilityBillResponse> history(Long contractId) {
        return utilityBillRepository.findByContractIdOrderByYearDescMonthDesc(contractId).stream()
                .map(UtilityBillResponse::from)
                .toList();
    }

    private Contract getActiveOwnedContract(Long ownerId, Long contractId) {
        Contract contract = contractRepository.findById(contractId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy hợp đồng"));
        if (!contract.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của hợp đồng này");
        }
        if (contract.getStatus() != ContractStatus.ACTIVE) {
            throw ApiException.badRequest("Hợp đồng không còn hiệu lực");
        }
        return contract;
    }
}
