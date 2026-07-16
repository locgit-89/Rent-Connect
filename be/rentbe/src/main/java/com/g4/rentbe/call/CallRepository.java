package com.g4.rentbe.call;

import com.g4.rentbe.common.enums.CallStatus;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CallRepository extends JpaRepository<Call, Long> {

    @org.springframework.data.jpa.repository.Query("""
            select c from Call c
            where c.caller.id = :userId or c.receiver.id = :userId
            order by c.createdAt desc
            """)
    List<Call> findAllForUser(Long userId);

    int countByReceiverIdAndStatusAndSeenFalse(Long receiverId, CallStatus status);

    List<Call> findByReceiverIdAndStatusAndSeenFalse(Long receiverId, CallStatus status);
}
