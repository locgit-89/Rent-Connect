package com.g4.rentbe.search;

import org.springframework.core.ParameterizedTypeReference;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

import java.util.List;
import java.util.Map;
import java.util.Optional;

/**
 * Geocode dia danh/dia chi bang Nominatim (OpenStreetMap, mien phi, khong can
 * API key) o phia backend - dung cho AI search (H10) khi cau tim kiem tu do
 * nhac den mot dia diem cu the (vd "cho Ben Thanh", "Ha Noi").
 */
@Service
public class NominatimGeocodingService {

    private final RestClient restClient = RestClient.builder()
            .baseUrl("https://nominatim.openstreetmap.org")
            .defaultHeader("User-Agent", "rentfull-app/1.0")
            .build();

    public record GeoPoint(double lat, double lng) {
    }

    /** Ma ISO3166-2-lvl4 cua Thanh pho Ho Chi Minh sau sap nhap hanh chinh
     * 2025 - dung de loai cac ket qua bi lech sang tinh/thanh khac du da gioi
     * han viewbox+bounded (2026-07-13: "20 Le Loi" tra ve ket qua dau tien o
     * My Tho, Dong Thap vi bounding box hinh chu nhat vo tinh trung mep tinh
     * giap ranh - khong the tin tuyet doi vao bounded=1). */
    private static final String HCMC_ISO_CODE = "VN-SG";

    public Optional<GeoPoint> geocode(String query) {
        if (query == null || query.isBlank()) {
            return Optional.empty();
        }
        try {
            List<Map<String, Object>> results = restClient.get()
                    .uri(uriBuilder -> uriBuilder.path("/search")
                            .queryParam("q", query)
                            .queryParam("format", "json")
                            .queryParam("addressdetails", 1)
                            .queryParam("limit", 5)
                            // Uu tien ket qua trong khu vuc TP.HCM (dung yeu cau dac ta app),
                            // tranh khop nham dia danh trung ten o tinh khac.
                            .queryParam("countrycodes", "vn")
                            .queryParam("viewbox", "106.35,11.16,107.03,10.35")
                            .queryParam("bounded", 1)
                            .build())
                    .retrieve()
                    .body(new ParameterizedTypeReference<List<Map<String, Object>>>() {
                    });
            if (results == null) {
                return Optional.empty();
            }
            // Chi nhan ket qua co ma hanh chinh dung la TP.HCM - vi bounded=1
            // van co the lot 1 ket qua o tinh khac khi toa do nam sat mep
            // viewbox (hinh chu nhat khong khop bien gioi hanh chinh thuc te,
            // vd "Le Loi" o My Tho/Dong Thap lot qua khi tim "20 Le Loi").
            for (Map<String, Object> candidate : results) {
                Object addressObj = candidate.get("address");
                if (addressObj instanceof Map<?, ?> address
                        && HCMC_ISO_CODE.equals(address.get("ISO3166-2-lvl4"))) {
                    double lat = Double.parseDouble(String.valueOf(candidate.get("lat")));
                    double lon = Double.parseDouble(String.valueOf(candidate.get("lon")));
                    return Optional.of(new GeoPoint(lat, lon));
                }
            }
            return Optional.empty();
        } catch (Exception e) {
            return Optional.empty();
        }
    }
}
