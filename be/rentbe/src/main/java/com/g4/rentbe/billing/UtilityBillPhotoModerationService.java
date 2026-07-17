package com.g4.rentbe.billing;

import com.fasterxml.jackson.annotation.JsonPropertyDescription;
import com.g4.rentbe.common.ai.ClaudeVisionService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

/**
 * Loi 2 (2026-07-16) - kiem duyet anh hoa don dien/nuoc bang Claude vision
 * truoc khi chap nhan upload (truoc day chap nhan bat ky anh nao). Chi
 * chap nhan anh thuc su la hoa don/bien lai dien/nuoc (doc duoc chi so
 * hoac so tien hoac noi dung hoa don) - tu choi anh nguoi, phong canh, do
 * vat khong lien quan, hoac anh khong doc duoc du lieu gi.
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class UtilityBillPhotoModerationService {

    private static final String SYSTEM_PROMPT = """
            Bạn là hệ thống kiểm duyệt ảnh tự động cho 1 ứng dụng quản lý cho thuê
            phòng trọ. Chủ nhà vừa tải lên 1 ảnh để đính kèm khi gửi thông báo tiền
            điện/nước hàng tháng cho khách thuê.

            Nhiệm vụ: xác định ảnh này có phải là ảnh chụp hóa đơn/biên lai tiền điện
            hoặc tiền nước thật hay không. Ảnh hợp lệ phải đọc được ít nhất MỘT trong
            các thông tin sau: chỉ số điện/nước (cũ hoặc mới), số tiền trên hóa đơn,
            hoặc nội dung/tiêu đề hóa đơn (tên công ty điện lực/cấp nước, kỳ thanh
            toán...).

            Nếu ảnh là ảnh người/chân dung, ảnh phong cảnh, ảnh đồ vật không liên quan,
            hoặc không đọc được bất kỳ chữ/số nào liên quan đến hóa đơn điện nước, hãy
            coi là KHÔNG hợp lệ.""";

    private final ClaudeVisionService claudeVisionService;

    public record ModerationVisionResult(
            @JsonPropertyDescription("true neu anh la hoa don/bien lai dien/nuoc hop le va doc duoc du lieu lien quan, false neu khong phai/khong doc duoc.")
            Boolean isValidBill,
            @JsonPropertyDescription("Neu isValidBill=false: giai thich ngan gon (1 cau) tai sao. Rong neu isValidBill=true.")
            String reason
    ) {
    }

    public record ModerationResult(boolean passed, String message) {
        static ModerationResult ok() {
            return new ModerationResult(true, null);
        }
    }

    public ModerationResult check(MultipartFile file) {
        try {
            ModerationVisionResult result = claudeVisionService.analyze(
                    SYSTEM_PROMPT,
                    "Hãy kiểm tra ảnh này và trả về kết quả.",
                    List.of(ClaudeVisionService.ImageInput.of(file)),
                    ModerationVisionResult.class
            );
            if (Boolean.TRUE.equals(result.isValidBill())) {
                return ModerationResult.ok();
            }
            String reason = result.reason() == null || result.reason().isBlank()
                    ? "Ảnh không phải hóa đơn điện/nước"
                    : result.reason();
            return new ModerationResult(false, "Hình ảnh không hợp lệ: " + reason
                    + ". Vui lòng chọn ảnh chụp hóa đơn/chỉ số điện hoặc nước rõ ràng.");
        } catch (Exception e) {
            // AI tam thoi khong kha dung - fail-open giong RoomModerationService
            // (xem giai thich trong file do): day chi la anh minh chung dinh kem,
            // khong phai buoc cot loi cua luong gui tien nha, 1 loi AI tam thoi
            // khong nen chan ca viec gui thong bao tien nha hang thang.
            log.warn("Kiểm duyệt ảnh hóa đơn AI không khả dụng, tạm coi như đã duyệt: {}", e.getMessage());
            return ModerationResult.ok();
        }
    }
}
