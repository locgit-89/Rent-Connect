package com.g4.rentbe.room;

import com.g4.rentbe.common.enums.RoomStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.math.BigDecimal;
import java.util.List;

public interface RoomRepository extends JpaRepository<Room, Long> {

    List<Room> findByOwnerId(Long ownerId);

    List<Room> findByOwnerIdAndStatus(Long ownerId, RoomStatus status);

    List<Room> findByStatus(RoomStatus status);

    List<Room> findByAddressId(Long addressId);

    long countByAddressId(Long addressId);

    /** Yeu cau 9 - chan trung ten phong trong cung 1 dia chi. */
    boolean existsByAddressIdAndTitleIgnoreCase(Long addressId, String title);

    boolean existsByAddressIdAndTitleIgnoreCaseAndIdNot(Long addressId, String title, Long id);

    long countByStatus(RoomStatus status);

    /** A2 (Dashboard Admin) - so nguoi dung da tung dang it nhat 1 phong (chu nha). */
    @Query("select count(distinct r.owner.id) from Room r")
    long countDistinctOwners();

    /** A2 (Dashboard Admin) - doanh thu uoc tinh = tong gia cac phong dang co trang thai da cho. */
    @Query("select coalesce(sum(r.price), 0) from Room r where r.status = :status")
    BigDecimal sumPriceByStatus(RoomStatus status);
}
