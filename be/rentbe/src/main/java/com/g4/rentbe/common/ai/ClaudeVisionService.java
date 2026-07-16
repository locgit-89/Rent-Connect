package com.g4.rentbe.common.ai;

import com.anthropic.client.AnthropicClient;
import com.anthropic.client.okhttp.AnthropicOkHttpClient;
import com.anthropic.models.messages.Base64ImageSource;
import com.anthropic.models.messages.ContentBlockParam;
import com.anthropic.models.messages.ImageBlockParam;
import com.anthropic.models.messages.MessageCreateParams;
import com.anthropic.models.messages.StructuredMessageCreateParams;
import com.anthropic.models.messages.TextBlockParam;
import com.g4.rentbe.common.exception.AiUnavailableException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;

/**
 * Thanh phan dung chung goi Claude vision (Haiku 4.5, model da dung san cho
 * AI search - xem search/AiQueryParser) de "nhin" anh va tra ve ket qua co
 * cau truc. Dung cho: EKYCService (yeu cau 1 - OCR CCCD + so khop khuon mat)
 * va kiem duyet anh phong (yeu cau 2). Day KHONG phai eKYC/kiem duyet noi
 * dung that cua nha cung cap chuyen biet (khong kiem tra giay to gia/
 * deepfake/tem bao an) - chi la suy luan thi giac cua 1 LLM da duoc tich
 * hop san trong du an, du dung de lam OCR/so sanh anh that (khong phai so
 * ngau nhien) - xem CLAUDE.md goc.
 */
@Component
@Slf4j
public class ClaudeVisionService {

    private static final String MODEL_ID = "claude-haiku-4-5";

    private final AnthropicClient client;

    public ClaudeVisionService(@Value("${anthropic.api-key:}") String apiKey) {
        this.client = AnthropicOkHttpClient.builder().apiKey(apiKey).build();
    }

    /** 1 anh de gui cho Claude - hoac tu MultipartFile (upload truc tiep) hoac tu byte[] da doc san tu dia. */
    public record ImageInput(byte[] data, String contentType) {
        public static ImageInput of(MultipartFile file) {
            try {
                return new ImageInput(file.getBytes(), file.getContentType());
            } catch (IOException e) {
                throw new IllegalStateException("Khong doc duoc file anh", e);
            }
        }

        public static ImageInput of(byte[] data, String contentType) {
            return new ImageInput(data, contentType);
        }
    }

    /**
     * Gui 1 hoac nhieu anh + 1 cau hoi cho Claude, yeu cau tra ve dung kieu
     * du lieu co cau truc {@code responseType}. Nem AiUnavailableException
     * neu goi API that bai (thieu key, mang loi...) - nguoi goi tu quyet
     * dinh xu ly the nao (vd EKYCService coi la REJECTED, khong duoc gia vo
     * da xac minh xong).
     */
    public <T> T analyze(String systemPrompt, String userText, List<ImageInput> images, Class<T> responseType) {
        List<ContentBlockParam> blocks = new ArrayList<>();
        for (ImageInput image : images) {
            blocks.add(ContentBlockParam.ofImage(ImageBlockParam.builder()
                    .source(Base64ImageSource.builder()
                            .data(Base64.getEncoder().encodeToString(image.data()))
                            .mediaType(mediaTypeOf(image.contentType()))
                            .build())
                    .build()));
        }
        blocks.add(ContentBlockParam.ofText(TextBlockParam.builder().text(userText).build()));

        StructuredMessageCreateParams<T> params = MessageCreateParams.builder()
                .model(MODEL_ID)
                .maxTokens(1024L)
                .system(systemPrompt)
                .outputConfig(responseType)
                .addUserMessageOfBlockParams(blocks)
                .build();

        try {
            return client.messages().create(params).content().stream()
                    .flatMap(block -> block.text().stream())
                    .findFirst()
                    .map(typed -> typed.text())
                    .orElseThrow(() -> new IllegalStateException("Claude vision khong tra ve noi dung"));
        } catch (Exception e) {
            log.warn("Goi Claude vision that bai: {}", e.getMessage());
            throw new AiUnavailableException(e);
        }
    }

    private Base64ImageSource.MediaType mediaTypeOf(String contentType) {
        if (contentType == null) return Base64ImageSource.MediaType.IMAGE_JPEG;
        return switch (contentType.toLowerCase()) {
            case "image/png" -> Base64ImageSource.MediaType.IMAGE_PNG;
            case "image/gif" -> Base64ImageSource.MediaType.IMAGE_GIF;
            case "image/webp" -> Base64ImageSource.MediaType.IMAGE_WEBP;
            default -> Base64ImageSource.MediaType.IMAGE_JPEG;
        };
    }
}
