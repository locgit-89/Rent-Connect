package com.g4.rentbe.comment;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface CommentRepository extends JpaRepository<Comment, Long> {

    List<Comment> findByRoomIdAndParentCommentIsNullOrderByCreatedAtAsc(Long roomId);

    List<Comment> findByParentCommentIdOrderByCreatedAtAsc(Long parentCommentId);
}
