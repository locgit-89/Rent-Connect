package com.g4.rentbe.report;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;

public interface RoomAppealRepository extends JpaRepository<RoomAppeal, Long> {

    @Query("select a from RoomAppeal a join fetch a.room join fetch a.owner order by a.createdAt desc")
    List<RoomAppeal> findAllWithDetailsOrderByCreatedAtDesc();
}
