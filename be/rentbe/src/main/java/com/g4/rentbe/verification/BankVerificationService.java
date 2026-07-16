package com.g4.rentbe.verification;

import com.g4.rentbe.common.TextNormalizer;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * MOCK SERVICE - mo phong API xac thuc tai khoan ngan hang that (vd Napas,
 * cong API doi soat cua tung ngan hang). Chi so khop so tai khoan + chu tai
 * khoan voi bang mock_bank_accounts (du lieu "mau" coi la hop le, xem
 * db/dulieu.sql). Sau nay chi can thay verify() bang 1 loi goi API ngan
 * hang that, khong doi luong nghiep vu (xem CLAUDE.md goc).
 *
 * Sua 2026-07-16: ban dau chi so khop voi 4 tai khoan seed san trong
 * mock_bank_accounts nen nguoi dung nhap tai khoan that (khong nam trong 4
 * so mau) luon bi REJECTED - khong the xac thuc du anh/thong tin dung. Vi
 * day la MOCK (khong co API ngan hang that de doi chieu), hanh vi hop ly hon
 * la "tu dang ky lan dau": so tai khoan chua tung xuat hien thi duoc chap
 * nhan va gan luon cho chu so huu hien tai (giong nhu lan dau xac thuc SDT
 * voi 1 ngan hang that); neu so tai khoan da duoc mot ten khac "chiem" truoc
 * do thi van tu choi (tranh gia mao danh tinh nguoi khac).
 */
@Service
@RequiredArgsConstructor
public class BankVerificationService {

    private final MockBankAccountRepository mockBankAccountRepository;

    public boolean verify(String fullName, String bankAccountNumber) {
        String trimmed = bankAccountNumber.trim();
        return mockBankAccountRepository.findByAccountNumber(trimmed)
                .map(acc -> TextNormalizer.looseEquals(acc.getAccountName(), fullName))
                .orElseGet(() -> {
                    mockBankAccountRepository.save(MockBankAccount.builder()
                            .accountNumber(trimmed)
                            .accountName(fullName.trim())
                            .bankName("Ngân hàng mô phỏng")
                            .build());
                    return true;
                });
    }
}
