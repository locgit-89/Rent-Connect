package com.g4.rentbe.map;

import com.g4.rentbe.address.Address;
import com.g4.rentbe.common.GeoUtils;
import com.g4.rentbe.common.enums.ContractStatus;
import com.g4.rentbe.common.enums.RoomStatus;
import com.g4.rentbe.contract.ContractRepository;
import com.g4.rentbe.contract.ContractTempRepository;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomFilterRequest;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.room.RoomResponse;
import com.g4.rentbe.room.RoomService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * H1/H10 (marker tren ban do, nhom theo dia chi) va H1G (danh sach phong
 * trong 1 dia chi khi bam icon) - yeu cau 1+2, 2026-07-12.
 *
 * yeu cau 5+6 (2026-07-15) - phong RENTED/PENDING_CONFIRMATION khong con la
 * "cong khai": mac dinh AN voi moi nguoi, CHI hien (va cho bam vao de binh
 * luan) voi chinh chu nha cua phong do hoac khach dang/sap thue phong do -
 * xem isVisibleToViewer()/colorFor().
 */
@Service
@RequiredArgsConstructor
public class MapService {

    private final RoomRepository roomRepository;
    private final RoomService roomService;
    private final ContractRepository contractRepository;
    private final ContractTempRepository contractTempRepository;

    @Transactional(readOnly = true)
    public List<MapMarkerResponse> markers(RoomFilterRequest filter, Long viewerId) {
        List<Room> candidates = visibleRoomPool(viewerId).stream()
                .filter(filter::matchesPriceAndAmenities)
                .toList();

        Map<Long, List<Room>> byAddress = candidates.stream()
                .collect(Collectors.groupingBy(r -> r.getAddress().getId()));

        return byAddress.values().stream()
                .map(rooms -> toMarker(rooms, filter, viewerId))
                .filter(marker -> matchesRadius(marker, filter))
                .toList();
    }

    /**
     * Tap hop phong "co the thay" tren ban do doi voi 1 viewer: AVAILABLE la
     * cong khai cho tat ca; RENTED/PENDING_CONFIRMATION chi them vao neu
     * viewer la chu nha cua phong do, hoac la khach dang thue (RENTED, hop
     * dong ACTIVE) / khach dang cho xac nhan (PENDING_CONFIRMATION, dang co
     * trong contracts_temp) cua chinh phong do.
     */
    private List<Room> visibleRoomPool(Long viewerId) {
        Map<Long, Room> pool = new LinkedHashMap<>();
        roomRepository.findByStatus(RoomStatus.AVAILABLE).forEach(r -> pool.put(r.getId(), r));
        if (viewerId != null) {
            roomRepository.findByOwnerId(viewerId).stream()
                    .filter(r -> r.getStatus() == RoomStatus.RENTED || r.getStatus() == RoomStatus.PENDING_CONFIRMATION)
                    .forEach(r -> pool.put(r.getId(), r));
            contractRepository.findByTenantIdAndStatus(viewerId, ContractStatus.ACTIVE).stream()
                    .map(c -> c.getRoom())
                    .filter(r -> r.getStatus() == RoomStatus.RENTED)
                    .forEach(r -> pool.put(r.getId(), r));
            contractTempRepository.findByTenantId(viewerId).stream()
                    .map(t -> t.getRoom())
                    .filter(r -> r.getStatus() == RoomStatus.PENDING_CONFIRMATION)
                    .forEach(r -> pool.put(r.getId(), r));
        }
        return new ArrayList<>(pool.values());
    }

    private boolean isOwnerOf(Room room, Long viewerId) {
        return viewerId != null && room.getOwner().getId().equals(viewerId);
    }

    private boolean isVisibleToViewer(Room room, Long viewerId) {
        if (room.getStatus() == RoomStatus.AVAILABLE) return true;
        if (isOwnerOf(room, viewerId)) {
            return room.getStatus() == RoomStatus.RENTED || room.getStatus() == RoomStatus.PENDING_CONFIRMATION;
        }
        if (viewerId == null) return false;
        if (room.getStatus() == RoomStatus.RENTED) {
            return contractRepository.findByRoomIdAndStatus(room.getId(), ContractStatus.ACTIVE)
                    .map(c -> c.getTenant().getId().equals(viewerId)).orElse(false);
        }
        if (room.getStatus() == RoomStatus.PENDING_CONFIRMATION) {
            return contractTempRepository.findByRoomId(room.getId())
                    .map(t -> t.getTenant().getId().equals(viewerId)).orElse(false);
        }
        return false;
    }

    /**
     * Sua 2026-07-16 - bang mau moi: "purple" = phong trong (AVAILABLE) cua
     * chinh minh, "yellow" = dang cho thue HOAC dang cho khach xac nhan (2
     * trang thai nay gio dung CHUNG 1 mau - khong con "black" rieng nua),
     * "default" = phong AVAILABLE cong khai/cua nguoi khac (FE hien do; con
     * mau xanh cho ket qua AI search la 1 lop highlight rieng o FE, khong
     * tinh o day).
     */
    private String colorFor(Room room, Long viewerId) {
        if (room.getStatus() == RoomStatus.RENTED || room.getStatus() == RoomStatus.PENDING_CONFIRMATION) {
            return "yellow";
        }
        return isOwnerOf(room, viewerId) ? "purple" : "default";
    }

    /**
     * Sua 2026-07-16 - "purple" uu tien cao nhat: dia chi co it nhat 1 phong
     * TRONG cua chinh minh thi luon uu tien bao "con phong de cho thue" hon
     * la "da co phong cho thue roi" (yellow), tranh chu nha bo sot phong
     * trong khi no nam chung dia chi voi phong da/dang cho thue.
     */
    private int colorPriority(String color) {
        return switch (color) {
            case "purple" -> 2;
            case "yellow" -> 1;
            default -> 0;
        };
    }

    /** H1G - danh sach phong tai 1 dia chi ma viewer duoc phep thay, sap xep on dinh tu tren xuong. */
    @Transactional(readOnly = true)
    public List<RoomResponse> roomsAtAddress(Long addressId, Long viewerId) {
        return roomRepository.findByAddressId(addressId).stream()
                .filter(r -> isVisibleToViewer(r, viewerId))
                .sorted(Comparator.comparing(Room::getId))
                .map(r -> roomService.toResponse(r, viewerId, null, null))
                .toList();
    }

    private boolean matchesRadius(MapMarkerResponse marker, RoomFilterRequest filter) {
        if (filter.centerLat() == null || filter.centerLng() == null || filter.radiusKm() == null) {
            return true;
        }
        double distance = GeoUtils.distanceKm(filter.centerLat(), filter.centerLng(), marker.latitude(), marker.longitude());
        return distance <= filter.radiusKm();
    }

    private MapMarkerResponse toMarker(List<Room> roomsAtAddress, RoomFilterRequest filter, Long viewerId) {
        Address address = roomsAtAddress.get(0).getAddress();
        Double distanceKm = filter.centerLat() != null && filter.centerLng() != null
                ? GeoUtils.distanceKm(filter.centerLat(), filter.centerLng(), address.getLatitude(), address.getLongitude())
                : null;
        String color = roomsAtAddress.stream()
                .map(r -> colorFor(r, viewerId))
                .max(Comparator.comparingInt(this::colorPriority))
                .orElse("default");
        return new MapMarkerResponse(
                address.getId(),
                address.getLabel(),
                address.getAddress(),
                address.getLatitude(),
                address.getLongitude(),
                roomsAtAddress.size(),
                distanceKm,
                color
        );
    }
}
