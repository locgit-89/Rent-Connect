package com.g4.rentbe.notification;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface NotificationRepository extends JpaRepository<Notification, Long> {

    List<Notification> findByUserIdOrderByCreatedAtDesc(Long userId);

    List<Notification> findByRoomIdAndUserIdAndRelatedTempId(Long roomId, Long userId, Long relatedTempId);

    boolean existsByUserIdAndReadFalse(Long userId);

    Optional<Notification> findByRelatedTempId(Long relatedTempId);
}
