package com.g4.rentbe.address;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.search.NominatimGeocodingService;
import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class AddressService {

    private final AddressRepository addressRepository;
    private final RoomRepository roomRepository;
    private final NominatimGeocodingService geocodingService;

    /** H28B "Xong" - luon geocode lai chuoi dia chi server-side, tu choi neu
     * khong khop duoc voi ban do (dam bao moi dia chi luu vao DB deu co
     * toa do hop le). */
    @Transactional
    public AddressResponse create(User owner, AddressRequest request) {
        NominatimGeocodingService.GeoPoint geo = geocodingService.geocode(request.address())
                .orElseThrow(() -> ApiException.badRequest("Địa chỉ này không thể khớp sang bản đồ được"));
        Address address = Address.builder()
                .owner(owner)
                .label(request.label())
                .address(request.address())
                .latitude(geo.lat())
                .longitude(geo.lng())
                .build();
        address = addressRepository.save(address);
        return AddressResponse.from(address, 0);
    }

    @Transactional(readOnly = true)
    public List<AddressResponse> myAddresses(Long ownerId) {
        return addressRepository.findByOwnerId(ownerId).stream()
                .map(a -> AddressResponse.from(a, roomRepository.countByAddressId(a.getId())))
                .toList();
    }

    /** H28B (sua dia chi da luu) - geocode lai giong het create(), vi dia chi
     * co the da doi chu, phai xac dinh lai toa do chu khong giu toa do cu. */
    @Transactional
    public AddressResponse update(Long ownerId, Long addressId, AddressRequest request) {
        Address address = getOwnedEntity(ownerId, addressId);
        NominatimGeocodingService.GeoPoint geo = geocodingService.geocode(request.address())
                .orElseThrow(() -> ApiException.badRequest("Địa chỉ này không thể khớp sang bản đồ được"));
        address.setLabel(request.label());
        address.setAddress(request.address());
        address.setLatitude(geo.lat());
        address.setLongitude(geo.lng());
        address = addressRepository.save(address);
        return AddressResponse.from(address, roomRepository.countByAddressId(address.getId()));
    }

    /** H28B (xoa dia chi da luu) - chan xoa neu con phong nao dang gan vao
     * dia chi nay (rang buoc RESTRICT o DB, nhung kiem tra truoc de bao loi
     * than thien thay vi de constraint violation tho). */
    @Transactional
    public void delete(Long ownerId, Long addressId) {
        Address address = getOwnedEntity(ownerId, addressId);
        if (roomRepository.countByAddressId(addressId) > 0) {
            throw ApiException.badRequest("Địa chỉ này đang có phòng, không thể xóa");
        }
        addressRepository.delete(address);
    }

    /** Dung khi RoomService can gan 1 phong vao dia chi - dam bao chu nha
     * khong the gan phong cua minh vao dia chi cua nguoi khac. */
    public Address getOwnedEntity(Long ownerId, Long addressId) {
        Address address = getEntity(addressId);
        if (!address.getOwner().getId().equals(ownerId)) {
            throw ApiException.forbidden("Bạn không phải chủ của địa chỉ này");
        }
        return address;
    }

    /** A4 (Admin) - lay dia chi bo qua kiem tra so huu, admin duoc sua phong cua bat ky chu nha nao. */
    public Address getEntity(Long addressId) {
        return addressRepository.findById(addressId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy địa chỉ"));
    }
}
