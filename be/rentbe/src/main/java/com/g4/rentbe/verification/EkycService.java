package com.g4.rentbe.verification;

import com.fasterxml.jackson.annotation.JsonPropertyDescription;
import com.g4.rentbe.common.ai.ClaudeVisionService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

/**
 * MOCK SERVICE - mo phong 1 nha cung cap eKYC that (vd VNPT eKYC, FPT.AI,
 * Trusting Social...). Kien truc tach rieng service nay khoi
 * OwnerVerificationService de sau nay CHI can thay noi dung ben trong
 * verify() bang 1 loi goi API cua nha cung cap that, khong doi luong nghiep
 * vu (xem CLAUDE.md goc, muc "Ly do su dung Mock Service").
 *
 * verify() o day dung that Claude vision (da tich hop san cho AI search) de
 * doc OCR tren anh CCCD that nguoi dung tai len - khong phai gia lap hoan
 * toan, nhung KHONG thay the duoc eKYC that: khong kiem tra giay to gia/
 * deepfake/tem bao an/QR code/liveness detection (nhung buoc nay can nha
 * cung cap chuyen biet, ngoai pham vi do an - xem giai thich trong CLAUDE.md).
 *
 * Sua 2026-07-16: BO buoc so khop khuon mat (truoc day so anh chan dung rieng
 * voi anh CCCD) - test that cho thay Claude vision so khop khuon mat qua
 * khong dang tin cay tren anh chup dien thoai thuong (bao "khong khop" ca
 * khi la cung 1 nguoi that), khien chu nha hop le luon bi REJECTED oan. Thay
 * bang man hinh "Dieu khoan hop dong" (contract_terms_screen.dart, FE) - chu
 * nha phai doc va bam Dong y truoc khi duoc gui ho so, dung vai tro "cam
 * ket" thay cho buoc sinh trac hoc khong dang tin cay.
 */
@Service
@RequiredArgsConstructor
public class EkycService {

    private static final String SYSTEM_PROMPT = """
            Bạn là hệ thống eKYC mô phỏng, phân tích 2 ảnh theo đúng thứ tự sau:
            (1) mặt trước Căn cước công dân Việt Nam, (2) mặt sau CCCD.

            Nhiệm vụ:
            - Đánh giá ảnh (1) có phải là ảnh chụp CCCD Việt Nam hợp lệ không (rõ nét,
              đúng định dạng thẻ CCCD, không bị che khuất/chỉnh sửa rõ ràng).
            - Đọc chính xác (OCR) họ tên, số CCCD (12 chữ số) từ ảnh (1), và địa chỉ
              thường trú từ ảnh (1) hoặc (2) (địa chỉ thường ở mặt sau).

            Hãy đánh giá nghiêm túc và thận trọng: nếu ảnh (1) không giống thẻ CCCD Việt
            Nam thật, đặt documentValid=false. Nếu không đọc được trường nào, để chuỗi
            rỗng cho trường đó, không bịa thông tin.""";

    private final ClaudeVisionService claudeVisionService;

    public record VisionResult(
            @JsonPropertyDescription("true neu anh (1) la anh CCCD Viet Nam hop le va ro net, false neu khong phai/khong ro.")
            Boolean documentValid,
            @JsonPropertyDescription("Ho ten day du doc duoc bang OCR tu anh (1). Chuoi rong neu khong doc duoc.")
            String ocrName,
            @JsonPropertyDescription("So CCCD (12 chu so) doc duoc bang OCR tu anh (1). Chuoi rong neu khong doc duoc.")
            String ocrCitizenId,
            @JsonPropertyDescription("Dia chi thuong tru doc duoc tu anh (1) hoac (2). Chuoi rong neu khong doc duoc.")
            String ocrAddress
    ) {
    }

    public record EkycResult(boolean success, boolean documentValid, String ocrName, String ocrCitizenId,
                              String ocrAddress) {
        static EkycResult failed() {
            return new EkycResult(false, false, "", "", "");
        }
    }

    public EkycResult verify(MultipartFile idFront, MultipartFile idBack) {
        try {
            VisionResult result = claudeVisionService.analyze(
                    SYSTEM_PROMPT,
                    "Hãy phân tích 2 ảnh theo đúng thứ tự đã mô tả và trả về kết quả.",
                    List.of(ClaudeVisionService.ImageInput.of(idFront),
                            ClaudeVisionService.ImageInput.of(idBack)),
                    VisionResult.class
            );
            return new EkycResult(
                    true,
                    Boolean.TRUE.equals(result.documentValid()),
                    result.ocrName() == null ? "" : result.ocrName(),
                    result.ocrCitizenId() == null ? "" : result.ocrCitizenId(),
                    result.ocrAddress() == null ? "" : result.ocrAddress()
            );
        } catch (Exception e) {
            // AI khong kha dung (thieu key, loi mang...) - coi nhu khong xac minh duoc,
            // OwnerVerificationService se REJECTED va chu nha co the gui lai sau.
            return EkycResult.failed();
        }
    }
}
