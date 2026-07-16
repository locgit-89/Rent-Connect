package com.g4.rentbe.room;

import org.springframework.data.jpa.repository.JpaRepository;

public interface RoomImageRepository extends JpaRepository<RoomImage, Long> {

    void deleteByRoomId(Long roomId);
}
