package com.g4.rentbe.room;

import com.g4.rentbe.common.GeoUtils;
import com.g4.rentbe.common.PriceFormatter;
import com.g4.rentbe.common.enums.RoomStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

public record RoomResponse(
        Long id,
        Long ownerId,
        String ownerName,
        String ownerPhone,
        String title,
        String description,
        Double area,
        Long addressId,
        String addressLabel,
        String address,
        Double latitude,
        Double longitude,
        BigDecimal price,
        String priceLabel,
        boolean hasWifi,
        boolean hasKitchen,
        boolean hasBalcony,
        RoomStatus status,
        List<String> images,
        double avgRating,
        long ratingCount,
        boolean favorite,
        boolean owner,
        Double distanceKm,
        Instant createdAt,
        // yeu cau 2/3/6 (2026-07-15)
        String reviewMessage,
        boolean reviewMessageRead,
        boolean photosEdited,
        boolean descriptionEdited,
        Long reportCount
) {

    public static RoomResponse from(Room room, double avgRating, long ratingCount,
                                     boolean favorite, boolean isOwner, Double viewerLat, Double viewerLng) {
        return from(room, avgRating, ratingCount, favorite, isOwner, viewerLat, viewerLng, null);
    }

    public static RoomResponse from(Room room, double avgRating, long ratingCount, boolean favorite, boolean isOwner,
                                     Double viewerLat, Double viewerLng, Long reportCount) {
        Double distanceKm = viewerLat != null && viewerLng != null
                ? GeoUtils.distanceKm(viewerLat, viewerLng, room.getAddress().getLatitude(), room.getAddress().getLongitude())
                : null;
        return new RoomResponse(
                room.getId(),
                room.getOwner().getId(),
                room.getOwner().getName(),
                room.getOwner().getPhone(),
                room.getTitle(),
                room.getDescription(),
                room.getArea(),
                room.getAddress().getId(),
                room.getAddress().getLabel(),
                room.getAddress().getAddress(),
                room.getAddress().getLatitude(),
                room.getAddress().getLongitude(),
                room.getPrice(),
                PriceFormatter.toShortLabel(room.getPrice()),
                room.isHasWifi(),
                room.isHasKitchen(),
                room.isHasBalcony(),
                room.getStatus(),
                room.getImages().stream().map(com.g4.rentbe.room.RoomImage::getUrl).toList(),
                avgRating,
                ratingCount,
                favorite,
                isOwner,
                distanceKm,
                room.getCreatedAt(),
                room.getReviewMessage(),
                room.isReviewMessageRead(),
                room.isPhotosEdited(),
                room.isDescriptionEdited(),
                reportCount
        );
    }
}
