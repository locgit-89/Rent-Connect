package com.g4.rentbe.verification;

import com.fasterxml.jackson.annotation.JsonPropertyDescription;
import com.g4.rentbe.common.ai.ClaudeVisionService;
import com.g4.rentbe.common.storage.FileStorageService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

/**
 * Nang cap (2026-07-16) - "quet truoc" anh CCCD ngay luc chu nha vua chon
 * anh (truoc khi bam "Gui xac minh"): OCR ho ten/so CCCD/dia chi de FE tu
 * dien vao cac o nhap ben duoi, VA (co gang, khong bat buoc) cat rieng anh
 * chan dung nho in tren mat truoc CCCD thanh 1 anh rieng de hien thi. Day la
 * tinh nang "tot hon neu lam duoc" - moi loi (AI khong kha dung, khong xac
 * dinh duoc vi tri anh chan dung, anh loi...) deu duoc nuot va tra ve ket
 * qua rong/thieu thay vi nem loi, vi day chi la tro giup nhap lieu, khong
 * phai buoc xac thuc chinh thuc (buoc do van o OwnerVerificationService,
 * doc lai anh that khi bam Gui xac minh).
 */
@Service
@RequiredArgsConstructor
@Slf4j
public class IdCardScanService {

    private static final String SYSTEM_PROMPT = """
            Bạn phân tích ảnh mặt trước Căn cước công dân Việt Nam (ảnh đầu tiên), và
            mặt sau nếu có (ảnh thứ hai). Nhiệm vụ:
            - Đọc chính xác (OCR) họ tên đầy đủ, số CCCD (12 chữ số), và địa chỉ thường
              trú (thường ở mặt sau nếu có ảnh đó, hoặc mặt trước nếu không).
            - Xác định vị trí ảnh chân dung nhỏ in trên mặt trước CCCD (ảnh đầu tiên):
              trả về toạ độ góc trên-trái (portraitX, portraitY) và kích thước
              (portraitWidth, portraitHeight), TẤT CẢ là TỈ LỆ từ 0.0 đến 1.0 so với
              chiều rộng/cao của ảnh mặt trước. Nếu không xác định được vị trí rõ ràng,
              để cả 4 trường này là null.

            Nếu không đọc được trường chữ nào, để chuỗi rỗng, không bịa thông tin.""";

    private final ClaudeVisionService claudeVisionService;
    private final FileStorageService fileStorageService;

    public record VisionResult(
            @JsonPropertyDescription("Ho ten day du doc duoc tu anh CCCD. Chuoi rong neu khong doc duoc.")
            String ocrName,
            @JsonPropertyDescription("So CCCD 12 chu so doc duoc. Chuoi rong neu khong doc duoc.")
            String ocrCitizenId,
            @JsonPropertyDescription("Dia chi thuong tru doc duoc. Chuoi rong neu khong doc duoc.")
            String ocrAddress,
            @JsonPropertyDescription("Toa do X (ti le 0.0-1.0) goc tren-trai vung anh chan dung tren CCCD. Null neu khong xac dinh duoc.")
            Double portraitX,
            @JsonPropertyDescription("Toa do Y (ti le 0.0-1.0) goc tren-trai vung anh chan dung tren CCCD. Null neu khong xac dinh duoc.")
            Double portraitY,
            @JsonPropertyDescription("Chieu rong (ti le 0.0-1.0) vung anh chan dung. Null neu khong xac dinh duoc.")
            Double portraitWidth,
            @JsonPropertyDescription("Chieu cao (ti le 0.0-1.0) vung anh chan dung. Null neu khong xac dinh duoc.")
            Double portraitHeight
    ) {
    }

    public record ScanResult(String ocrName, String ocrCitizenId, String ocrAddress, String portraitUrl) {
        static ScanResult empty() {
            return new ScanResult("", "", "", null);
        }
    }

    public ScanResult scan(MultipartFile idFront, MultipartFile idBack) {
        try {
            List<ClaudeVisionService.ImageInput> images = new ArrayList<>();
            images.add(ClaudeVisionService.ImageInput.of(idFront));
            if (idBack != null && !idBack.isEmpty()) {
                images.add(ClaudeVisionService.ImageInput.of(idBack));
            }
            VisionResult result = claudeVisionService.analyze(
                    SYSTEM_PROMPT,
                    "Hãy phân tích ảnh theo đúng mô tả và trả về kết quả.",
                    images,
                    VisionResult.class
            );
            String portraitUrl = tryCropPortrait(idFront, result);
            return new ScanResult(
                    result.ocrName() == null ? "" : result.ocrName(),
                    result.ocrCitizenId() == null ? "" : result.ocrCitizenId(),
                    result.ocrAddress() == null ? "" : result.ocrAddress(),
                    portraitUrl
            );
        } catch (Exception e) {
            // Chi la tro giup nhap lieu (khong phai buoc xac thuc chinh thuc) - AI
            // loi thi tra ve rong de chu nha tu dien tay, khong chan luong nhap.
            log.warn("Quet truoc CCCD that bai: {}", e.getMessage());
            return ScanResult.empty();
        }
    }

    /** Co gang cat rieng vung anh chan dung tren CCCD - tra ve null neu khong the (khong nem loi). */
    private String tryCropPortrait(MultipartFile idFront, VisionResult result) {
        if (result.portraitX() == null || result.portraitY() == null
                || result.portraitWidth() == null || result.portraitHeight() == null) {
            return null;
        }
        try {
            BufferedImage full = ImageIO.read(new ByteArrayInputStream(idFront.getBytes()));
            if (full == null) return null;
            int w = full.getWidth();
            int h = full.getHeight();
            int x = clamp((int) Math.round(result.portraitX() * w), 0, w - 1);
            int y = clamp((int) Math.round(result.portraitY() * h), 0, h - 1);
            int cw = clamp((int) Math.round(result.portraitWidth() * w), 1, w - x);
            int ch = clamp((int) Math.round(result.portraitHeight() * h), 1, h - y);
            BufferedImage cropped = full.getSubimage(x, y, cw, ch);
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            ImageIO.write(cropped, "png", out);
            return fileStorageService.store(out.toByteArray(), "png", "verification");
        } catch (IOException | IllegalArgumentException e) {
            log.warn("Khong cat duoc anh chan dung tu CCCD: {}", e.getMessage());
            return null;
        }
    }

    private int clamp(int value, int min, int max) {
        return Math.max(min, Math.min(max, value));
    }
}
