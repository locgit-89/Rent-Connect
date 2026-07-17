package com.g4.rentbe.search;

import com.g4.rentbe.address.Address;
import com.g4.rentbe.address.AddressRepository;
import com.g4.rentbe.common.GeoUtils;
import com.g4.rentbe.common.TextNormalizer;
import com.g4.rentbe.common.enums.RoomStatus;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.room.RoomResponse;
import com.g4.rentbe.room.RoomService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Comparator;
import java.util.List;
import java.util.Optional;

/**
 * H10 - tim kiem bang AI: dung {@link AiQueryParser} (Claude API) de hieu cau
 * tim kiem tu do, UU TIEN tim dia diem duoc nhac den TRONG DATABASE (dia chi
 * that da luu) truoc, chi geocode qua Nominatim khi khong khop dia chi nao
 * co san (yeu cau 3, 2026-07-16 - dia danh chung chung nhu "cho Ben Thanh"
 * khong co trong DB). Neu khong co phong nao trong khu vuc dang xem thi tu
 * dong mo rong tim ra ca thanh pho va goi y phong gan nhat phu hop.
 */
@Service
@RequiredArgsConstructor
public class AiSearchService {

    /** H1 - mac dinh lay Nha tho Duc Ba lam tam khi FE khong truyen toa do hien tai. */
    private static final double DEFAULT_CENTER_LAT = 10.779783;
    private static final double DEFAULT_CENTER_LNG = 106.699019;
    private static final double DEFAULT_RADIUS_KM = 5.0;

    private static final String MESSAGE_NEARBY =
            "Phòng bạn muốn tìm hiện tại không có trong khu vực này. Tôi đã tìm thấy một phòng "
                    + "phù hợp với yêu cầu của bạn nhưng ở vị trí xa hơn.";
    private static final String MESSAGE_NOT_FOUND =
            "Không tìm thấy phòng nào phù hợp với yêu cầu của bạn.";
    private static final String MESSAGE_AI_UNAVAILABLE =
            "Tìm kiếm bằng AI hiện không khả dụng, vui lòng thử lại sau.";

    private final RoomRepository roomRepository;
    private final RoomService roomService;
    private final AiQueryParser aiQueryParser;
    private final NominatimGeocodingService geocodingService;
    private final AddressRepository addressRepository;

    @Transactional(readOnly = true)
    public AiSearchResponse search(AiSearchRequest request, Long viewerId) {
        AiQueryParser.ParsedQuery parsed;
        try {
            parsed = aiQueryParser.parse(request.query());
        } catch (AiSearchUnavailableException e) {
            // Loi 1 - AI that su khong goi duoc (thieu/sai API key, mang loi...)
            // -> bao ro cho nguoi dung, KHONG chay tiep buoc tim "phong bat ky"
            // ben duoi vi buoc do khong con dung AI nua.
            return new AiSearchResponse(false, false, MESSAGE_AI_UNAVAILABLE, null);
        }

        double anchorLat = request.lat() != null ? request.lat() : DEFAULT_CENTER_LAT;
        double anchorLng = request.lng() != null ? request.lng() : DEFAULT_CENTER_LNG;
        if (parsed.locationQuery() != null) {
            // Yeu cau 3 - thu khop voi 1 dia chi CO SAN trong database truoc
            // (chinh xac tuyet doi, khong phu thuoc chat luong geocode ben
            // ngoai cho ten duong/khu vuc ma Nominatim de hieu sai/khong
            // nhan ra). Chi geocode qua Nominatim khi khong co dia chi nao
            // trong DB khop (vd dia danh chung chung nhu "cho Ben Thanh").
            Optional<Address> dbMatch = findAddressMatchingText(parsed.locationQuery());
            if (dbMatch.isPresent()) {
                anchorLat = dbMatch.get().getLatitude();
                anchorLng = dbMatch.get().getLongitude();
            } else {
                var geo = geocodingService.geocode(parsed.locationQuery());
                if (geo.isPresent()) {
                    anchorLat = geo.get().lat();
                    anchorLng = geo.get().lng();
                }
            }
        }

        double radiusKm = parsed.maxDistanceMeters() != null
                ? parsed.maxDistanceMeters() / 1000.0
                : (request.radiusKm() != null ? request.radiusKm() : DEFAULT_RADIUS_KM);

        List<Room> candidates = roomRepository.findByStatus(RoomStatus.AVAILABLE).stream()
                .filter(r -> matchesFilters(r, parsed))
                .toList();

        double fLat = anchorLat;
        double fLng = anchorLng;
        Comparator<Room> byDistance = Comparator.comparingDouble(
                r -> GeoUtils.distanceKm(fLat, fLng, r.getAddress().getLatitude(), r.getAddress().getLongitude()));
        // "phong re nhat"/"phong gia cao nhat" (khong kem con so cu the) -> uu
        // tien theo gia, lay khoang cach chi de phan xu khi cung gia (xem AiQueryParser).
        // Yeu cau 3 (2026-07-16) - "phong gia 6 trieu" (targetPriceVnd, khong phai
        // nguong min/max): uu tien phong gan mien gia yeu cau nhat, phong cung
        // gia (chenh lech = 0) hoac gan bang nhau thi phan xu tiep bang khoang
        // cach toi anchor (GPS neu bat dinh vi > ghim tren ban do neu co > tam
        // ban do mac dinh - FE da tu quyet dinh anchor nao gui len, xem
        // map_screen.dart, o day chi can dung dung anchorLat/anchorLng).
        Comparator<Room> ranking;
        if (parsed.targetPriceVnd() != null) {
            ranking = Comparator.comparingDouble((Room r) ->
                    Math.abs(r.getPrice().doubleValue() - parsed.targetPriceVnd())).thenComparing(byDistance);
        } else if (Boolean.TRUE.equals(parsed.sortByCheapest())) {
            ranking = Comparator.comparing(Room::getPrice).thenComparing(byDistance);
        } else if (Boolean.TRUE.equals(parsed.sortByMostExpensive())) {
            ranking = Comparator.comparing(Room::getPrice).reversed().thenComparing(byDistance);
        } else {
            ranking = byDistance;
        }

        Room bestInArea = candidates.stream()
                .filter(r -> GeoUtils.distanceKm(fLat, fLng, r.getAddress().getLatitude(), r.getAddress().getLongitude()) <= radiusKm)
                .min(ranking)
                .orElse(null);
        if (bestInArea != null) {
            RoomResponse response = roomService.toResponse(bestInArea, viewerId, anchorLat, anchorLng);
            return new AiSearchResponse(true, false, null, response);
        }

        Room bestAnywhere = candidates.stream().min(ranking).orElse(null);
        if (bestAnywhere != null) {
            RoomResponse response = roomService.toResponse(bestAnywhere, viewerId, anchorLat, anchorLng);
            return new AiSearchResponse(false, true, MESSAGE_NEARBY, response);
        }

        return new AiSearchResponse(false, false, MESSAGE_NOT_FOUND, null);
    }

    /**
     * Yeu cau 3 - so sanh "long-khoan" (bo dau, thuong hoa - TextNormalizer,
     * da dung cho OCR/ngan hang) giua locationQuery va label/address da luu,
     * de "To Hien Thanh" (khong dau) van khop duoc voi "Tô Hiến Thành" that
     * trong DB du nguoi dung go khong dau/thieu tu. Uu tien dia chi co ten
     * (label) khop truoc, roi moi den dia chi day du (address).
     */
    private Optional<Address> findAddressMatchingText(String locationQuery) {
        String normalizedQuery = TextNormalizer.normalize(locationQuery);
        if (normalizedQuery.isBlank()) return Optional.empty();
        List<Address> all = addressRepository.findAll();
        Optional<Address> byLabel = all.stream()
                .filter(a -> TextNormalizer.normalize(a.getLabel()).contains(normalizedQuery))
                .findFirst();
        if (byLabel.isPresent()) return byLabel;
        return all.stream()
                .filter(a -> TextNormalizer.normalize(a.getAddress()).contains(normalizedQuery))
                .findFirst();
    }

    private boolean matchesFilters(Room room, AiQueryParser.ParsedQuery parsed) {
        if (parsed.maxPriceVnd() != null
                && room.getPrice().compareTo(BigDecimal.valueOf(parsed.maxPriceVnd())) > 0) {
            return false;
        }
        if (parsed.minPriceVnd() != null
                && room.getPrice().compareTo(BigDecimal.valueOf(parsed.minPriceVnd())) < 0) {
            return false;
        }
        if (Boolean.TRUE.equals(parsed.wifi()) && !room.isHasWifi()) return false;
        if (Boolean.TRUE.equals(parsed.kitchen()) && !room.isHasKitchen()) return false;
        if (Boolean.TRUE.equals(parsed.balcony()) && !room.isHasBalcony()) return false;
        return true;
    }
}
