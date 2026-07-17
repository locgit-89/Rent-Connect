package com.g4.rentbe.contract;

import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.message.SystemMessageService;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;

/**
 * Yeu cau 1 (2026-07-16) - thong nhat logic thoi han hop dong: ngay ket thuc
 * la moveInDate.plusMonths(durationMonths) CHINH XAC theo ngay (vd vao o
 * 20/01/2026 + 2 thang = het han 20/03/2026, KHONG lam tron ve dau/cuoi
 * thang). Tien nha van gui theo chu ky co dinh ngay 01 hang thang cho thang
 * truoc (UtilityBillService, khong doi) - rieng biet voi ngay het han hop
 * dong, nen 2 su kien nay khong dung 1 thong bao: day la thong bao THU HAI,
 * chi bao "hop dong da het han", gui dung vao ngay het han (khong doi ngay
 * 01 thang sau) de chu nha biet ngay ma khong phai cho.
 *
 * Luu y (da giai thich cho nguoi dung): so ngay le giua ngay het han
 * (20/03) va cuoi thang (31/03) hien VAN duoc tinh tien nha nguyen thang o
 * UtilityBillService.computeRentCharge() - ham do chi tinh prorate cho
 * THANG DAU (luc vao o), chua prorate cho thang cuoi khi hop dong ket thuc
 * giua thang. Day la 1 gioi han da biet, chua duoc yeu cau sua trong yeu
 * cau nay (chi yeu cau thong bao rieng + nut do), can quyet dinh them neu
 * muon sua.
 */
@Service
@RequiredArgsConstructor
public class ContractExpiryNotificationService {

    private final ContractRepository contractRepository;
    private final SystemMessageService systemMessageService;

    /** Chay moi ngay luc 8h sang - kiem tra hop dong nao vua dung ngay het han hom nay. */
    @Scheduled(cron = "0 0 8 * * *")
    @Transactional
    public void notifyContractsExpiringToday() {
        LocalDate today = LocalDate.now();
        for (Contract contract : contractRepository.findByStatusAndDurationMonthsIsNotNull(ContractStatus.ACTIVE)) {
            LocalDate endDate = contract.getMoveInDate().plusMonths(contract.getDurationMonths());
            if (endDate.isEqual(today)) {
                systemMessageService.send(null, contract.getOwner(), contract.getRoom(),
                        "Hợp đồng thuê phòng \"" + contract.getRoom().getTitle() + "\" đã hết hạn hôm nay ("
                                + endDate + "). Vui lòng gia hạn hợp đồng hoặc kết thúc cho thuê.",
                        null);
            }
        }
    }
}
