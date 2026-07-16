package com.g4.rentbe.message;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface MessageRepository extends JpaRepository<Message, Long> {

    @org.springframework.data.jpa.repository.Query("""
            select m from Message m
            where (m.sender.id = :userA and m.receiver.id = :userB)
               or (m.sender.id = :userB and m.receiver.id = :userA)
            order by m.createdAt asc
            """)
    List<Message> findConversation(Long userA, Long userB);

    List<Message> findByReceiverIdOrderByCreatedAtDesc(Long receiverId);

    boolean existsByReceiverIdAndReadFalse(Long receiverId);

    int countByReceiverIdAndReadFalse(Long receiverId);

    @org.springframework.data.jpa.repository.Query("""
            select m from Message m
            where m.sender.id = :userId or m.receiver.id = :userId
            order by m.createdAt desc
            """)
    List<Message> findAllForUser(Long userId);

    List<Message> findBySenderIdAndReceiverIdAndReadFalse(Long senderId, Long receiverId);

    List<Message> findBySenderIsNullAndReceiverIdOrderByCreatedAtDesc(Long receiverId);
}
