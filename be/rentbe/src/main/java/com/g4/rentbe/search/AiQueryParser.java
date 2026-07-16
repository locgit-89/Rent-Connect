package com.g4.rentbe.search;

import com.anthropic.client.AnthropicClient;
import com.anthropic.client.okhttp.AnthropicOkHttpClient;
import com.anthropic.models.messages.MessageCreateParams;
import com.anthropic.models.messages.StructuredMessageCreateParams;
import com.fasterxml.jackson.annotation.JsonPropertyDescription;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/**
 * H10 - gọi Claude API (Haiku, chi phí thấp, đủ dùng cho tác vụ trích xuất
 * ngắn gọn này) để phân tích câu tìm kiếm tự do (địa điểm/giá/khoảng
 * cách/tiện ích) thành các tiêu chí có cấu trúc. Cần điền
 * ANTHROPIC_API_KEY thật (biến môi trường) trước khi dùng thật - xem
 * application.properties.
 *
 * Lưu ý (Lỗi 1, 2026-07-10): prompt PHẢI viết bằng tiếng Việt có dấu đầy đủ
 * - tiếng Việt không dấu rất mơ hồ (nhiều chữ khác nhau trùng thành 1 chuỗi,
 * ví dụ "anh"/"ánh"/"ành"/"ảnh"/"ạnh"/"ãnh"), khiến model dễ hiểu sai ý định,
 * đặc biệt với câu chứa số như "quận 5"/"quận 6" (dễ bị nhầm số đó là giá).
 */
@Component
@Slf4j
public class AiQueryParser {

    private static final String MODEL_ID = "claude-haiku-4-5";

    private static final String SYSTEM_PROMPT = """
            Bạn là bộ máy phân tích câu tìm kiếm phòng trọ cho thuê tại khu vực \
            Thành phố Hồ Chí Minh, Việt Nam. Người dùng có thể gõ tiếng Việt \
            KHÔNG DẤU (ví dụ "quan 5", "tim phong gia re nhat") - hãy tự hiểu \
            đúng ý định như thể câu đó được gõ có dấu đầy đủ trước khi trích \
            xuất, đừng để việc thiếu dấu làm bạn suy diễn sai.

            Hệ thống CHỈ hỗ trợ lọc theo đúng 3 tiện ích: wifi, bếp, ban công. \
            Nếu câu nhắc tới tiện ích khác không nằm trong 3 loại này (ví dụ \
            máy lạnh, nội thất, chỗ để xe, an ninh...), KHÔNG được gán bừa nó \
            vào wifi/kitchen/balcony - cứ để 3 trường đó là null như bình \
            thường, hệ thống sẽ tự bỏ qua tiêu chí không hỗ trợ được.

            Chỉ điền maxPriceVnd/minPriceVnd khi người dùng nêu RÕ một NGƯỠNG giá \
            có từ chỉ hướng rõ ràng (ví dụ "dưới 2 triệu" -> maxPriceVnd, "trên 2 \
            triệu" -> minPriceVnd, "từ 1 đến 3 triệu" -> cả hai). Nếu người dùng \
            nêu một mức giá CỤ THỂ nhưng KHÔNG kèm từ chỉ hướng (ví dụ "giá 6 \
            triệu", "tầm 6 triệu", "khoảng 6 triệu", "mức giá 6 triệu") thì đó là \
            MỤC TIÊU muốn tìm gần đúng - dùng targetPriceVnd = 6000000, KHÔNG dùng \
            maxPriceVnd/minPriceVnd (không được loại bỏ phòng chỉ vì giá không \
            khớp tuyệt đối, hệ thống sẽ tự ưu tiên phòng gần mức giá này nhất).

            Nếu câu chỉ nói chung chung kiểu "rẻ nhất", "giá tốt", "giá thấp nhất" \
            mà KHÔNG có con số nào, tuyệt đối không tự bịa ra một con số - thay \
            vào đó đặt sortByCheapest = true và để maxPriceVnd/minPriceVnd/ \
            targetPriceVnd là null. Một con số xuất hiện trong câu không có nghĩa \
            nó luôn là giá tiền - ví dụ "quận 5" hay "quận 6" là tên địa danh (đưa \
            vào locationQuery), KHÔNG phải giá hay khoảng cách.

            Ví dụ cách trích xuất đúng:
            - "quan 5" -> locationQuery="Quận 5", mọi trường khác đều null.
            - "quan 6" -> locationQuery="Quận 6", mọi trường khác đều null.
            - "tim phong gia re nhat" -> sortByCheapest=true, mọi trường khác null.
            - "phong nao gia cao nhat" / "phong dat nhat" -> sortByMostExpensive=true, \
              mọi trường khác null (KHÔNG được tự bịa một con số minPriceVnd nào cho \
              trường hợp này, vì người dùng không nêu con số cụ thể).
            - "phong duoi 2 trieu gan cho ben thanh" -> locationQuery="chợ Bến \
              Thành", maxPriceVnd=2000000, các trường khác null.
            - "tim phong gia 6 trieu" / "phong tam 6 trieu" -> targetPriceVnd=6000000, \
              các trường khác null (đây KHÔNG phải ngưỡng dưới/trên).
            - "tim phong co day du noi that" -> "nội thất" không phải tiêu chí \
              hệ thống hỗ trợ -> mọi trường đều null (không suy diễn gán cho \
              wifi/kitchen/balcony).

            Hãy trích xuất chính xác các tiêu chí tìm kiếm từ câu của người dùng.""";

    private final AnthropicClient client;

    public AiQueryParser(@Value("${anthropic.api-key:}") String apiKey) {
        this.client = AnthropicOkHttpClient.builder().apiKey(apiKey).build();
    }

    public record ParsedQuery(
            @JsonPropertyDescription("Địa danh/địa chỉ/khu vực người dùng nhắc đến để tìm quanh đó, "
                    + "ví dụ 'chợ Bến Thành', 'Hà Nội', 'Quận 5'. Null nếu câu không nhắc đến địa "
                    + "điểm cụ thể nào.")
            String locationQuery,
            @JsonPropertyDescription("Giá thuê tối đa tính bằng VND, CHỈ điền khi người dùng nêu rõ "
                    + "một con số/mức giá cụ thể, ví dụ 'dưới 2 triệu' nghĩa là 2000000. Null nếu "
                    + "không đề cập con số cụ thể nào (kể cả trường hợp nói chung chung như 'rẻ "
                    + "nhất' mà không có con số - dùng sortByCheapest cho trường hợp đó). Một con số "
                    + "xuất hiện trong câu không mặc nhiên là giá tiền - ví dụ 'Quận 5' là địa danh.")
            Long maxPriceVnd,
            @JsonPropertyDescription("Giá thuê tối thiểu tính bằng VND, CHỈ điền khi người dùng nêu "
                    + "rõ một con số cụ thể. Null nếu không đề cập con số cụ thể nào.")
            Long minPriceVnd,
            @JsonPropertyDescription("Mức giá MỤC TIÊU (VND) khi người dùng nêu một con số cụ thể "
                    + "nhưng KHÔNG kèm từ chỉ hướng như 'dưới'/'trên'/'từ...đến' (ví dụ 'giá 6 triệu', "
                    + "'tầm 6 triệu'). Null trong mọi trường hợp khác, kể cả khi đã dùng maxPriceVnd/"
                    + "minPriceVnd (không dùng đồng thời cả hai loại cho cùng 1 con số).")
            Long targetPriceVnd,
            @JsonPropertyDescription("Khoảng cách tối đa tính bằng mét, tính từ địa điểm được nhắc "
                    + "đến trong câu (locationQuery). Nếu người dùng nói 'X phút đi bộ' thì quy đổi "
                    + "với tốc độ đi bộ trung bình khoảng 80 mét/phút. Nếu nói 'X km' thì đổi ra mét. "
                    + "Null nếu không đề cập khoảng cách.")
            Long maxDistanceMeters,
            @JsonPropertyDescription("true nếu người dùng yêu cầu phòng có wifi, ngược lại null.")
            Boolean wifi,
            @JsonPropertyDescription("true nếu người dùng yêu cầu phòng có bếp/nhà bếp, ngược lại null.")
            Boolean kitchen,
            @JsonPropertyDescription("true nếu người dùng yêu cầu phòng có ban công, ngược lại null.")
            Boolean balcony,
            @JsonPropertyDescription("true nếu người dùng muốn tìm phòng CÓ GIÁ THẤP NHẤT/RẺ NHẤT "
                    + "mà KHÔNG đưa ra con số cụ thể nào (ví dụ 'phòng rẻ nhất', 'giá thấp nhất khu "
                    + "vực này'). Null/false trong mọi trường hợp khác, kể cả khi người dùng đã nêu "
                    + "rõ một con số giá (lúc đó dùng maxPriceVnd/minPriceVnd, không dùng trường này).")
            Boolean sortByCheapest,
            @JsonPropertyDescription("true nếu người dùng muốn tìm phòng CÓ GIÁ CAO NHẤT/ĐẮT NHẤT "
                    + "mà KHÔNG đưa ra con số cụ thể nào (ví dụ 'phòng giá cao nhất', 'phòng đắt "
                    + "nhất khu này'). Null/false trong mọi trường hợp khác. KHÔNG được tự bịa ra "
                    + "minPriceVnd để mô phỏng ý này - dùng đúng trường sortByMostExpensive.")
            Boolean sortByMostExpensive
    ) {
        static ParsedQuery empty() {
            return new ParsedQuery(null, null, null, null, null, null, null, null, null, null);
        }
    }

    /**
     * Loi 1 (2026-07-13, sua lai) - ban truoc bat loi goi Anthropic API roi
     * am tham tra ve ParsedQuery.empty(), khien AiSearchService fallback sang
     * "tim phong bat ky bo qua tieu chi" - thuc chat khong con la tim kiem
     * bang AI nua (dung yeu cau nguoi dung: chi dung AI, khong tich hop tim
     * kiem thong thuong). Gio nem AiSearchUnavailableException de tang goi
     * (AiSearchService) tra loi ro rang "AI khong kha dung" thay vi gia vo da
     * tim kiem xong.
     */
    public ParsedQuery parse(String query) {
        StructuredMessageCreateParams<ParsedQuery> params = MessageCreateParams.builder()
                .model(MODEL_ID)
                .maxTokens(1024L)
                .system(SYSTEM_PROMPT)
                .outputConfig(ParsedQuery.class)
                .addUserMessage(query)
                .build();

        try {
            ParsedQuery result = client.messages().create(params).content().stream()
                    .flatMap(block -> block.text().stream())
                    .findFirst()
                    .map(typed -> typed.text())
                    .orElse(ParsedQuery.empty());
            return sanitize(result);
        } catch (Exception e) {
            log.warn("Gọi Anthropic API cho AI search thất bại: {}", e.getMessage());
            throw new AiSearchUnavailableException(e);
        }
    }

    /**
     * Loi 1 (2026-07-14) - co che structured output cua SDK anthropic-java
     * khong giu duoc ngu nghia "null" cho cac truong record: khi model khong
     * co thong tin de dien, no tra ve gia tri mac dinh cua kieu du lieu
     * (0 cho Long, "" cho String) thay vi null thuc su. Vi du cau "quan 1"
     * (khong he nhac gia) van tra ve maxPriceVnd=0 - code cu hieu nham day la
     * "gia toi da = 0d" va loc bo TOAN BO phong (khong phong nao gia 0d), khien
     * tim kiem AI luon bao "khong tim thay" du DB co phong AVAILABLE that.
     * Chuan hoa lai o day: 0/rong nghia la "khong de cap", doi thanh null.
     */
    private ParsedQuery sanitize(ParsedQuery p) {
        return new ParsedQuery(
                blankToNull(p.locationQuery()),
                zeroToNull(p.maxPriceVnd()),
                zeroToNull(p.minPriceVnd()),
                zeroToNull(p.targetPriceVnd()),
                zeroToNull(p.maxDistanceMeters()),
                p.wifi(),
                p.kitchen(),
                p.balcony(),
                p.sortByCheapest(),
                p.sortByMostExpensive()
        );
    }

    private String blankToNull(String s) {
        return (s == null || s.isBlank()) ? null : s;
    }

    private Long zeroToNull(Long v) {
        return (v == null || v == 0L) ? null : v;
    }
}
