package com.g4.rentbe.address;

import java.time.Instant;

public record AddressResponse(
        Long id,
        Long ownerId,
        String label,
        String address,
        Double latitude,
        Double longitude,
        long roomCount,
        Instant createdAt
) {

    public static AddressResponse from(Address address, long roomCount) {
        return new AddressResponse(
                address.getId(),
                address.getOwner().getId(),
                address.getLabel(),
                address.getAddress(),
                address.getLatitude(),
                address.getLongitude(),
                roomCount,
                address.getCreatedAt()
        );
    }
}
