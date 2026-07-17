package com.g4.rentbe.common.storage;

import com.g4.rentbe.common.exception.ApiException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;

import javax.imageio.ImageIO;
import java.awt.Color;
import java.awt.Font;
import java.awt.FontMetrics;
import java.awt.Graphics2D;
import java.awt.image.BufferedImage;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;

/** Luu file anh (avatar H9, anh phong H28) vao dia cuc bo, phuc vu qua WebMvcConfig static mapping /uploads/**. */
@Service
@Slf4j
public class FileStorageService {

    private final Path root;

    public FileStorageService(@Value("${app.upload.dir}") String uploadDir) {
        this.root = Path.of(uploadDir).toAbsolutePath().normalize();
        try {
            Files.createDirectories(root);
        } catch (IOException e) {
            throw new IllegalStateException("Không thể tạo thư mục lưu file: " + root, e);
        }
    }

    public String store(MultipartFile file, String subDir) {
        if (file == null || file.isEmpty()) {
            throw ApiException.badRequest("File rỗng");
        }
        try {
            Path dir = root.resolve(subDir).normalize();
            Files.createDirectories(dir);

            String original = file.getOriginalFilename() == null ? "" : file.getOriginalFilename();
            String ext = original.contains(".") ? original.substring(original.lastIndexOf('.')) : "";
            String filename = UUID.randomUUID() + ext;

            Path target = dir.resolve(filename);
            file.transferTo(target);

            return "/uploads/" + subDir + "/" + filename;
        } catch (IOException e) {
            throw new IllegalStateException("Không thể lưu file", e);
        }
    }

    /**
     * Luu truc tiep 1 mang byte (khong phai MultipartFile) - dung cho anh do
     * backend TU SINH RA (vd anh chan dung duoc cat ra tu CCCD boi
     * IdCardScanService), khong phai anh nguoi dung upload thang.
     */
    public String store(byte[] data, String extension, String subDir) {
        try {
            Path dir = root.resolve(subDir).normalize();
            Files.createDirectories(dir);
            String filename = UUID.randomUUID() + "." + extension;
            Files.write(dir.resolve(filename), data);
            return "/uploads/" + subDir + "/" + filename;
        } catch (IOException e) {
            throw new IllegalStateException("Không thể lưu file", e);
        }
    }

    /**
     * Doc lai byte cua 1 file da luu tu duong dan tuong doi tra ve boi
     * store() (vd "/uploads/rooms/xxx.jpg") - dung khi can gui lai anh cho
     * Claude vision sau khi anh da duoc upload roi (yeu cau 2 - kiem duyet
     * anh phong luc RoomService.createRoom, khong con la MultipartFile nua).
     */
    public byte[] read(String relativeUrl) {
        try {
            String stripped = relativeUrl.startsWith("/uploads/") ? relativeUrl.substring("/uploads/".length()) : relativeUrl;
            return Files.readAllBytes(root.resolve(stripped).normalize());
        } catch (IOException e) {
            throw new IllegalStateException("Không đọc được file: " + relativeUrl, e);
        }
    }

    private String toRelative(String url) {
        return url.startsWith("/uploads/") ? url.substring("/uploads/".length()) : url;
    }

    /**
     * Don rac (UploadCleanupService) - xoa moi file duoi thu muc uploads/ MA
     * KHONG nam trong tap hop duong dan dang thuc su duoc 1 dong du lieu nao
     * tham chieu (avatar/anh phong/CCCD/bien lai...). Tra ve so file da xoa.
     * Chi xoa file, khong dong gi den du lieu trong DB.
     */
    public int deleteUnreferenced(Set<String> referencedRelativeUrls) {
        Set<String> normalized = referencedRelativeUrls.stream()
                .map(this::toRelative)
                .collect(Collectors.toSet());
        int[] deleted = {0};
        try (Stream<Path> stream = Files.walk(root)) {
            stream.filter(Files::isRegularFile).forEach(path -> {
                String rel = root.relativize(path).toString().replace('\\', '/');
                if (!normalized.contains(rel)) {
                    try {
                        Files.delete(path);
                        deleted[0]++;
                    } catch (IOException e) {
                        log.warn("Không xóa được file mồ côi {}: {}", path, e.getMessage());
                    }
                }
            });
        } catch (IOException e) {
            log.warn("Không đọc được thư mục uploads để dọn rác: {}", e.getMessage());
        }
        return deleted[0];
    }

    /**
     * IdPhotoRedactionService - GHI ĐÈ (không xóa) 1 file đã lưu bằng 1 ảnh
     * che thay thế, giữ nguyên đường dẫn/tên file (nên cột DB tham chiếu file
     * đó, vd owner_verifications.id_front_url, vẫn hợp lệ - tài khoản vẫn
     * hoạt động/đã xác thực bình thường, chỉ có nội dung ảnh thật bị xóa).
     * Dùng khi cần chia sẻ/nộp bài dự án mà không muốn lộ ảnh CCCD thật.
     */
    public void overwriteWithPlaceholder(String relativeUrl, String label) throws IOException {
        Path target = root.resolve(toRelative(relativeUrl)).normalize();
        if (!Files.exists(target)) return;
        String name = target.getFileName().toString().toLowerCase(Locale.ROOT);
        String formatName = name.endsWith(".png") ? "png" : "jpg";

        BufferedImage img = new BufferedImage(640, 400, BufferedImage.TYPE_INT_RGB);
        Graphics2D g = img.createGraphics();
        g.setColor(new Color(55, 55, 60));
        g.fillRect(0, 0, 640, 400);
        g.setColor(Color.WHITE);
        g.setFont(new Font("Arial", Font.BOLD, 26));
        FontMetrics fm = g.getFontMetrics();
        int textWidth = fm.stringWidth(label);
        g.drawString(label, (640 - textWidth) / 2, 200);
        g.dispose();
        ImageIO.write(img, formatName, target.toFile());
    }
}
