package com.g4.rentbe.room;

import com.g4.rentbe.address.Address;
import com.g4.rentbe.address.AddressService;
import com.g4.rentbe.admin.AuditLogService;
import com.g4.rentbe.common.GeoUtils;
import com.g4.rentbe.common.enums.ReportStatus;
import com.g4.rentbe.common.enums.RoomStatus;
import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.favorite.FavoriteRepository;
import com.g4.rentbe.message.SystemMessageService;
import com.g4.rentbe.rating.RatingRepository;
import com.g4.rentbe.report.RoomReport;
import com.g4.rentbe.report.RoomReportRepository;
import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;

/**
 * spring.jpa.open-in-view=false -> moi method public duoc goi truc tiep tu
 * Controller ma co doc lazy association (owner/images...) sau khi fetch phai
 * tu danh dau @Transactional de fetch va convert sang Response cung mot
 * session, neu khong se gap LazyInitializationException (session da dong).
 */
@Service
@RequiredArgsConstructor
public class RoomService {

    /** yeu cau 2/3 - cac trang thai "dang cho duyet", khong hien tren H11B/ban do, co trang rieng. */
    private static final Set<RoomStatus> PENDING_STATUSES =
            Set.of(RoomStatus.PENDING_REVIEW, RoomStatus.HIDDEN_BY_ADMIN, RoomStatus.PENDING_ADMIN_REVIEW);

    private final RoomRepository roomRepository;
    private final RatingRepository ratingRepository;
    private final FavoriteRepository favoriteRepository;
    private final SystemMessageService systemMessageService;
    private final AuditLogService auditLogService;
    private final AddressService addressService;
    private final RoomModerationService roomModerationService;
    private final RoomReportRepository roomReportRepository;

    @Transactional
    public RoomResponse createRoom(User owner, RoomRequest request) {
        // yeu cau 1 (2026-07-15): phai xac thuc chu nha (mock eKYC) truoc khi
        // duoc dang phong lan dau - FE kiem tra truoc de dieu huong sang man
        // hinh xac thuc, nhung BAT BUOC chan lai o day (khong chi tin FE).
        if (!owner.isOwnerVerified()) {
            throw ApiException.forbidden("Bạn cần xác thực danh tính chủ nhà trước khi đăng phòng");
        }
        requireCompleteRoom(request);
        requireUniqueTitleInAddress(request.addressId(), request.title(), null);
        Room room = buildRoom(owner, request);
        // yeu cau 2 - kiem duyet anh bang AI ngay sau khi luu (dong bo, don gian
        // hoa cho do an - khong can hang doi/webhook). Phong bat dau PENDING_REVIEW
        // (xem buildRoom), runModeration() se chuyen sang AVAILABLE neu dat.
        runModeration(room);
        return toResponse(room, owner.getId(), null, null);
    }

    /** Yeu cau 9 - khong duoc trung ten phong trong cung 1 dia chi. */
    private void requireUniqueTitleInAddress(Long addressId, String title, Long excludeRoomId) {
        boolean duplicate = excludeRoomId == null
                ? roomRepository.existsByAddressIdAndTitleIgnoreCase(addressId, title)
                : roomRepository.existsByAddressIdAndTitleIgnoreCaseAndIdNot(addressId, title, excludeRoomId);
        if (duplicate) {
            throw ApiException.badRequest("Tên phòng này đã tồn tại trong địa chỉ đã chọn");
        }
    }

    /**
     * Yeu cau 6 (2026-07-12): bat buoc dien du thong tin + it nhat 1 anh
     * truoc khi luu phong o H28 - bo sung cho @Valid tren RoomRequest (chi
     * check title/price/addressId non-null), khong thay the.
     */
    private void requireCompleteRoom(RoomRequest request) {
        if (request.title() == null || request.title().isBlank()
                || request.description() == null || request.description().isBlank()
                || request.area() == null
                || request.addressId() == null
                || request.price() == null
                || request.imageUrls() == null || request.imageUrls().isEmpty()) {
            throw ApiException.badRequest("Vui lòng điền đầy đủ thông tin và tải lên ít nhất 1 ảnh trước khi lưu phòng");
        }
    }

    private Room buildRoom(User owner, RoomRequest request) {
        Address address = addressService.getOwnedEntity(owner.getId(), request.addressId());
        Room room = Room.builder()
                .owner(owner)
                .title(request.title())
                .description(request.description())
                .area(request.area())
                .address(address)
                .price(request.price())
                .hasWifi(request.hasWifi())
                .hasKitchen(request.hasKitchen())
                .hasBalcony(request.hasBalcony())
                // yeu cau 2 - moi phong luon bat dau PENDING_REVIEW, chi AI duyet
                // xong (runModeration, goi ngay sau khi tao) moi chuyen AVAILABLE.
                .status(RoomStatus.PENDING_REVIEW)
                .build();
        applyImages(room, request.imageUrls());
        return roomRepository.save(room);
    }

    @Transactional
    public RoomResponse updateRoom(Long ownerId, Long roomId, RoomRequest request) {
        Room room = getOwnedRoom(ownerId, roomId);
        if (room.getStatus() == RoomStatus.RENTED) {
            throw ApiException.forbidden("Phòng đang cho thuê, chỉ có thể sửa giá/ghi chú hợp đồng ở trang Quản lý");
        }
        if (PENDING_STATUSES.contains(room.getStatus())) {
            throw ApiException.forbidden("Phòng đang chờ duyệt, vui lòng sửa ở trang \"Phòng đang chờ duyệt\"");
        }
        requireUniqueTitleInAddress(request.addressId(), request.title(), roomId);
        Address address = addressService.getOwnedEntity(ownerId, request.addressId());
        room.setTitle(request.title());
        room.setDescription(request.description());
        room.setArea(request.area());
        room.setAddress(address);
        room.setPrice(request.price());
        room.setHasWifi(request.hasWifi());
        room.setHasKitchen(request.hasKitchen());
        room.setHasBalcony(request.hasBalcony());
        applyImages(room, request.imageUrls());
        room = roomRepository.save(room);
        return toResponse(room, ownerId, null, null);
    }

    public void deleteRoom(Long ownerId, Long roomId) {
        Room room = getOwnedRoom(ownerId, roomId);
        // H30: chi phong trong (AVAILABLE), da vo hieu hoa (DISABLED - yeu cau 6),
        // hoac dang cho duyet (yeu cau 2/3 - nut "Huy them") moi duoc xoa.
        boolean deletable = room.getStatus() == RoomStatus.AVAILABLE
                || room.getStatus() == RoomStatus.DISABLED
                || PENDING_STATUSES.contains(room.getStatus());
        if (!deletable) {
            throw ApiException.forbidden("Chỉ phòng đang trống mới được xóa (H30)");
        }
        roomRepository.delete(room);
    }

    /** yeu cau 2 - trang "Phòng đang chờ duyệt": PENDING_REVIEW (AI) + HIDDEN_BY_ADMIN/PENDING_ADMIN_REVIEW (yeu cau 3, dung chung UI). */
    @Transactional(readOnly = true)
    public List<RoomResponse> pendingRooms(Long ownerId) {
        return roomRepository.findByOwnerId(ownerId).stream()
                .filter(r -> PENDING_STATUSES.contains(r.getStatus()))
                .map(r -> toResponse(r, ownerId, null, null))
                .toList();
    }

    /** yeu cau 2 - chu nha bam "Xem thông báo", danh dau da doc (tat badge do). */
    @Transactional
    public void markReviewMessageRead(Long ownerId, Long roomId) {
        Room room = getOwnedRoom(ownerId, roomId);
        room.setReviewMessageRead(true);
        roomRepository.save(room);
    }

    /**
     * yeu cau 2/3 - chu nha sua lai phong dang PENDING_REVIEW (bi AI tu choi)
     * hoac HIDDEN_BY_ADMIN (bi admin an) va luu lai. PENDING_REVIEW -> chay
     * lai AI. HIDDEN_BY_ADMIN -> chuyen PENDING_ADMIN_REVIEW cho admin duyet
     * tay (tinh photos_edited/description_edited de admin biet da sua gi).
     */
    @Transactional
    public RoomResponse resubmitRoom(Long ownerId, Long roomId, RoomRequest request) {
        Room room = getOwnedRoom(ownerId, roomId);
        if (!PENDING_STATUSES.contains(room.getStatus()) || room.getStatus() == RoomStatus.PENDING_ADMIN_REVIEW) {
            throw ApiException.forbidden("Phòng này không ở trạng thái chờ sửa lại");
        }
        requireCompleteRoom(request);
        requireUniqueTitleInAddress(request.addressId(), request.title(), roomId);
        Address address = addressService.getOwnedEntity(ownerId, request.addressId());

        boolean wasHiddenByAdmin = room.getStatus() == RoomStatus.HIDDEN_BY_ADMIN;
        String newImagesJoined = String.join(",", request.imageUrls());

        room.setTitle(request.title());
        room.setDescription(request.description());
        room.setArea(request.area());
        room.setAddress(address);
        room.setPrice(request.price());
        room.setHasWifi(request.hasWifi());
        room.setHasKitchen(request.hasKitchen());
        room.setHasBalcony(request.hasBalcony());

        if (wasHiddenByAdmin) {
            room.setDescriptionEdited(!Objects.equals(nullToEmpty(room.getHiddenSnapshotDescription()), nullToEmpty(request.description())));
            room.setPhotosEdited(!Objects.equals(nullToEmpty(room.getHiddenSnapshotImages()), newImagesJoined));
        }
        applyImages(room, request.imageUrls());

        if (wasHiddenByAdmin) {
            room.setStatus(RoomStatus.PENDING_ADMIN_REVIEW);
            room.setReviewMessage(null);
            room.setReviewMessageRead(true);
            room = roomRepository.save(room);
        } else {
            room = roomRepository.save(room);
            runModeration(room);
        }
        return toResponse(room, ownerId, null, null);
    }

    private String nullToEmpty(String s) {
        return s == null ? "" : s;
    }

    /** yeu cau 2 - goi AI kiem duyet anh, cap nhat status/review_message theo ket qua. */
    private void runModeration(Room room) {
        RoomModerationService.ModerationResult result = roomModerationService.check(
                room.getImages().stream().map(RoomImage::getUrl).toList());
        if (result.passed()) {
            room.setStatus(RoomStatus.AVAILABLE);
            room.setReviewMessage(null);
            room.setReviewMessageRead(true);
        } else {
            room.setStatus(RoomStatus.PENDING_REVIEW);
            room.setReviewMessage(result.message());
            room.setReviewMessageRead(false);
        }
        roomRepository.save(room);
    }

    // ---- yeu cau 3 (Admin web) - hanh dong dung chung cho trang Bao cao phong + Xet duyet phong ----

    /** yeu cau 3 - admin gui thong bao rieng cho 1 phong (hien trong nut "Xem thong bao" cua the phong, KHONG phai chat Tin nhan - giong yeu cau 2). */
    @Transactional
    public void adminNotifyOwner(User admin, Long roomId, String content) {
        Room room = getEntity(roomId);
        room.setReviewMessage(content);
        room.setReviewMessageRead(false);
        roomRepository.save(room);
        resolvePendingReportsForRoom(roomId);
        auditLogService.log(admin, "GUI_THONG_BAO_PHONG", "ROOM", roomId, content);
    }

    /** yeu cau 3 - an tam thoi khoi ban do do bao cao hop ly, cho chu nha sua roi admin duyet tay lai. */
    @Transactional
    public void adminHide(User admin, Long roomId, String content) {
        Room room = getEntity(roomId);
        room.setHiddenSnapshotDescription(room.getDescription());
        room.setHiddenSnapshotImages(String.join(",", room.getImages().stream().map(RoomImage::getUrl).toList()));
        room.setPhotosEdited(false);
        room.setDescriptionEdited(false);
        room.setStatus(RoomStatus.HIDDEN_BY_ADMIN);
        room.setReviewMessage(content == null || content.isBlank()
                ? "Phòng của bạn đã bị quản trị viên ẩn tạm thời do có báo cáo vi phạm. Vui lòng chỉnh sửa lại thông tin/hình ảnh và lưu lại để hệ thống xét duyệt."
                : content);
        room.setReviewMessageRead(false);
        roomRepository.save(room);
        resolvePendingReportsForRoom(roomId);
        auditLogService.log(admin, "AN_PHONG", "ROOM", roomId, content);
    }

    /**
     * yeu cau 3 - admin thay phong da on: neu dang HIDDEN_BY_ADMIN/PENDING_ADMIN_REVIEW/
     * PENDING_REVIEW thi tra lai AVAILABLE, con neu goi tu trang Bao cao (phong van dang
     * AVAILABLE/RENTED binh thuong, chi la dong bao cao lai) thi GIU NGUYEN
     * trang thai hien tai - khong duoc ghi de RENTED thanh AVAILABLE.
     *
     * Sua loi (2026-07-16): PENDING_REVIEW (AI tu choi luc dang phong) truoc
     * day KHONG nam trong dieu kien nay - bam "Chap nhan" tu trang Rooms cua
     * Admin (loc voi PENDING_REVIEW) van tra ve thanh cong nhung KHONG doi
     * status that su, khien phong ket lai o PENDING_REVIEW vinh vien va mat
     * luon reviewMessage (chu nha khong con thay ly do AI tu choi nua). Them
     * PENDING_REVIEW vao day de admin co the ghi de 1 quyet dinh AI sai
     * (false positive) ma khong can chu nha doi anh.
     */
    @Transactional
    public void adminApprove(User admin, Long roomId) {
        Room room = getEntity(roomId);
        if (room.getStatus() == RoomStatus.HIDDEN_BY_ADMIN || room.getStatus() == RoomStatus.PENDING_ADMIN_REVIEW
                || room.getStatus() == RoomStatus.PENDING_REVIEW) {
            room.setStatus(RoomStatus.AVAILABLE);
        }
        room.setReviewMessage(null);
        room.setReviewMessageRead(true);
        room.setHiddenSnapshotDescription(null);
        room.setHiddenSnapshotImages(null);
        room.setPhotosEdited(false);
        room.setDescriptionEdited(false);
        roomRepository.save(room);
        resolvePendingReportsForRoom(roomId);
        auditLogService.log(admin, "DUYET_PHONG", "ROOM", roomId, null);
    }

    private void resolvePendingReportsForRoom(Long roomId) {
        List<RoomReport> pending = roomReportRepository.findByRoomIdAndStatus(roomId, ReportStatus.PENDING);
        for (RoomReport r : pending) {
            r.setStatus(ReportStatus.RESOLVED);
        }
        roomReportRepository.saveAll(pending);
    }

    /**
     * yeu cau 6 - admin gui thong bao (qua Tin nhan that, sender=null hien
     * "Hệ thống" - xem ghi chu trong SystemMessageService) + vo hieu hoa
     * vinh vien phong nay khoi ban do. Neu dang RENTED thi cho den khi het
     * hop dong moi thuc su DISABLED (xem ContractService.end()).
     */
    @Transactional
    public void adminNotifyAndDisable(User admin, Long roomId, String content) {
        Room room = getEntity(roomId);
        systemMessageService.send(null, room.getOwner(), null, content, null);
        if (room.getStatus() == RoomStatus.RENTED) {
            room.setPendingDisable(true);
        } else {
            room.setStatus(RoomStatus.DISABLED);
            room.setPendingDisable(false);
        }
        roomRepository.save(room);
        auditLogService.log(admin, "VO_HIEU_HOA_PHONG", "ROOM", roomId, content);
    }

    public Room getEntity(Long roomId) {
        return roomRepository.findById(roomId).orElseThrow(() -> ApiException.notFound("Không tìm thấy phòng"));
    }

    @Transactional(readOnly = true)
    public RoomResponse getDetail(Long roomId, Long viewerId, Double viewerLat, Double viewerLng) {
        Room room = getEntity(roomId);
        return toResponse(room, viewerId, viewerLat, viewerLng);
    }

    /** H11A/H11B - danh sach phong "chinh thuc" (khong gom cac trang thai dang cho duyet - xem pendingRooms()). */
    @Transactional(readOnly = true)
    public List<RoomResponse> myRooms(Long ownerId) {
        return roomRepository.findByOwnerId(ownerId).stream()
                .filter(r -> !PENDING_STATUSES.contains(r.getStatus()))
                .map(r -> toResponse(r, ownerId, null, null))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<RoomResponse> search(RoomFilterRequest filter, Long viewerId) {
        List<Room> candidates = roomRepository.findByStatus(RoomStatus.AVAILABLE);
        List<RoomResponse> result = new ArrayList<>();
        for (Room room : candidates) {
            if (!filter.matchesPriceAndAmenities(room)) continue;

            if (filter.centerLat() != null && filter.centerLng() != null && filter.radiusKm() != null) {
                double distance = GeoUtils.distanceKm(filter.centerLat(), filter.centerLng(),
                        room.getAddress().getLatitude(), room.getAddress().getLongitude());
                if (distance > filter.radiusKm()) continue;
            }
            result.add(toResponse(room, viewerId, filter.centerLat(), filter.centerLng()));
        }
        return result;
    }

    private Room getOwnedRoom(Long ownerId, Long roomId) {
        Room room = getEntity(roomId);
        if (!room.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của phòng này");
        }
        return room;
    }

    private void applyImages(Room room, List<String> imageUrls) {
        room.getImages().clear();
        if (imageUrls == null) {
            return;
        }
        for (int i = 0; i < imageUrls.size(); i++) {
            room.getImages().add(RoomImage.builder()
                    .room(room)
                    .url(imageUrls.get(i))
                    .sortOrder(i)
                    .build());
        }
    }

    public RoomResponse toResponse(Room room, Long viewerId, Double viewerLat, Double viewerLng) {
        List<com.g4.rentbe.rating.Rating> ratings = ratingRepository.findByRoomId(room.getId());
        double avg = ratings.stream().mapToInt(com.g4.rentbe.rating.Rating::getStars).average().orElse(0);
        boolean isOwner = viewerId != null && room.getOwner().getId().equals(viewerId);
        boolean favorite = viewerId != null && favoriteRepository.existsByUserIdAndRoomId(viewerId, room.getId());
        return RoomResponse.from(room, avg, ratings.size(), favorite, isOwner, viewerLat, viewerLng);
    }

    /** A4 (trang Admin web) - toan bo phong moi chu nha, khong qua kiem tra so huu. Kem so lan bi bao cao (yeu cau 6). */
    @Transactional(readOnly = true)
    public List<RoomResponse> adminSearch(RoomStatus status, Long ownerId, String query) {
        String q = query == null ? "" : query.trim().toLowerCase();
        return roomRepository.findAll().stream()
                .filter(r -> status == null || r.getStatus() == status)
                .filter(r -> ownerId == null || r.getOwner().getId().equals(ownerId))
                .filter(r -> q.isEmpty()
                        || r.getTitle().toLowerCase().contains(q)
                        || r.getAddress().getAddress().toLowerCase().contains(q))
                .map(r -> RoomResponse.from(r, avgRating(r), ratingCount(r), false, false, null, null,
                        roomReportRepository.countByRoomId(r.getId())))
                .toList();
    }

    /** yeu cau 3 - trang "Xet duyet phong" cua Admin: danh sach cho PENDING_ADMIN_REVIEW (chu nha da sua sau khi bi an). */
    @Transactional(readOnly = true)
    public List<RoomResponse> adminPendingReview() {
        return roomRepository.findByStatus(RoomStatus.PENDING_ADMIN_REVIEW).stream()
                .map(r -> toResponse(r, null, null, null))
                .toList();
    }

    private double avgRating(Room room) {
        List<com.g4.rentbe.rating.Rating> ratings = ratingRepository.findByRoomId(room.getId());
        return ratings.stream().mapToInt(com.g4.rentbe.rating.Rating::getStars).average().orElse(0);
    }

    private long ratingCount(Room room) {
        return ratingRepository.findByRoomId(room.getId()).size();
    }

    /** A4 - admin sua truc tiep thong tin phong (khong can la chu nha), dung khi can dinh chinh du lieu sai/nhay cam. */
    @Transactional
    public RoomResponse adminUpdate(User admin, Long roomId, RoomRequest request) {
        Room room = getEntity(roomId);
        room.setTitle(request.title());
        room.setDescription(request.description());
        room.setArea(request.area());
        room.setAddress(addressService.getEntity(request.addressId()));
        room.setPrice(request.price());
        room.setHasWifi(request.hasWifi());
        room.setHasKitchen(request.hasKitchen());
        room.setHasBalcony(request.hasBalcony());
        applyImages(room, request.imageUrls());
        room = roomRepository.save(room);
        auditLogService.log(admin, "SUA_PHONG", "ROOM", roomId, null);
        return toResponse(room, null, null, null);
    }

    /** A4 - admin chu dong phat hien vi pham (khong qua bao cao cua user khac), xoa phong + canh bao chu nha. */
    @Transactional
    public void adminDelete(User admin, Long roomId) {
        Room room = getEntity(roomId);
        // room=null (khong phai `room`) - phong nay sap bi xoa trong CUNG
        // transaction, gan Message.room vao 1 Room chuan bi bi remove() se
        // lam Hibernate nem TransientPropertyValueException luc flush/commit
        // (xem messages.room_id ON DELETE SET NULL trong db/dulieu.sql - cot
        // nay von duoc thiet ke la nullable/de trong khi phong khong con ton
        // tai). Ten phong da co san trong noi dung text nen khong can gan FK.
        systemMessageService.send(null, room.getOwner(), null,
                "Phòng \"" + room.getTitle() + "\" của bạn đã bị quản trị viên xóa do vi phạm tiêu chuẩn cộng đồng", null);
        String detail = room.getTitle();
        roomRepository.delete(room);
        auditLogService.log(admin, "XOA_PHONG", "ROOM", roomId, detail);
    }
}
