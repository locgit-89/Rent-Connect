package com.g4.rentbe.room;

import com.fasterxml.jackson.annotation.JsonPropertyDescription;
import com.g4.rentbe.common.ai.ClaudeVisionService;
import com.g4.rentbe.common.storage.FileStorageService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * yeu cau 2 - kiem duyet anh phong bang AI truoc khi phong duoc hien tren
 * ban do: dung Claude vision (da tich hop san, xem common/ai/ClaudeVisionService)
 * de kiem tra tat ca anh chu nha tai len co phai anh phong khong (tu choi
 * neu la anh dong vat/nguoi/khong lien quan).
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class RoomModerationService {

    private static final String SYSTEM_PROMPT = """
            Bạn là hệ thống kiểm duyệt ảnh tự động cho 1 ứng dụng đăng tin cho thuê
            phòng trọ. Bạn sẽ nhận được nhiều ảnh theo đúng thứ tự chủ nhà đã tải
            lên khi đăng tin 1 phòng.

            Nhiệm vụ: kiểm tra xem TẤT CẢ ảnh có phải là ảnh chụp phòng/nhà cho thuê
            hay không (nội thất, không gian phòng, ban công, bếp, nhà vệ sinh, mặt
            tiền nhà, khung cảnh xung quanh phòng...). Nếu có BẤT KỲ ảnh nào là ảnh
            động vật, ảnh chân dung/selfie người, hoặc ảnh rõ ràng không liên quan gì
            đến phòng ốc, hãy coi là KHÔNG hợp lệ.

            Hãy khoan dung với ảnh chất lượng thấp/góc chụp xấu miễn là vẫn nhận ra
            đó là ảnh phòng ốc thật - chỉ từ chối khi nội dung ảnh rõ ràng sai chủ đề.""";

    private final ClaudeVisionService claudeVisionService;
    private final FileStorageService fileStorageService;

    public record ModerationVisionResult(
            @JsonPropertyDescription("true neu TAT CA anh deu la anh phong/nha cho thue hop le, false neu co it nhat 1 anh khong hop le (dong vat, nguoi, khong lien quan).")
            Boolean allRoomPhotos,
            @JsonPropertyDescription("Neu allRoomPhotos=false: giai thich ngan gon (1 cau) anh thu may khong hop le va vi sao, vi du 'Ảnh thứ 2 là ảnh con chó, không phải ảnh phòng'. Rong neu allRoomPhotos=true.")
            String reason
    ) {
    }

    public record ModerationResult(boolean passed, String message) {
        static ModerationResult ok() {
            return new ModerationResult(true, null);
        }
    }

    public ModerationResult check(List<String> imageUrls) {
        try {
            List<ClaudeVisionService.ImageInput> images = imageUrls.stream()
                    .map(url -> ClaudeVisionService.ImageInput.of(fileStorageService.read(url), guessContentType(url)))
                    .toList();
            ModerationVisionResult result = claudeVisionService.analyze(
                    SYSTEM_PROMPT,
                    "Hãy kiểm tra " + images.size() + " ảnh theo đúng thứ tự và trả về kết quả.",
                    images,
                    ModerationVisionResult.class
            );
            if (Boolean.TRUE.equals(result.allRoomPhotos())) {
                return ModerationResult.ok();
            }
            String reason = result.reason() == null || result.reason().isBlank()
                    ? "Có ảnh không phải ảnh phòng"
                    : result.reason();
            return new ModerationResult(false, "Hình ảnh không phù hợp: " + reason
                    + ". Vui lòng đổi ảnh khác để hệ thống xét duyệt.");
        } catch (Exception e) {
            // AI tam thoi khong kha dung (thieu key, loi mang...) - "fail-open": coi
            // nhu da duyet thay vi ket phong vinh vien o trang thai cho, vi day la
            // tinh nang tu dong hoa cho TOAN BO luong dang phong (khac AI search -
            // noi nguoi dung chu dong bam tim va co the thu lai) - 1 loi AI tam thoi
            // khong nen chan ca tinh nang dang phong cua ca ung dung. Quyet dinh nay
            // duoc ghi lai trong docs/giaithich150726.txt de nguoi dung xem lai.
            log.warn("Kiểm duyệt ảnh AI không khả dụng, tạm coi như đã duyệt: {}", e.getMessage());
            return ModerationResult.ok();
        }
    }

    private String guessContentType(String url) {
        String lower = url.toLowerCase();
        if (lower.endsWith(".png")) return "image/png";
        if (lower.endsWith(".gif")) return "image/gif";
        if (lower.endsWith(".webp")) return "image/webp";
        return "image/jpeg";
    }
}
