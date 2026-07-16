package com.g4.rentbe.comment;

import java.time.Instant;
import java.util.List;

public record CommentResponse(
        Long id,
        Long roomId,
        Long userId,
        String userName,
        String userAvatarUrl,
        Long parentCommentId,
        String content,
        boolean mine,
        String authorRole,
        Instant createdAt,
        Instant updatedAt,
        List<CommentResponse> replies
) {

    public static CommentResponse from(Comment c, Long viewerId, String authorRole, List<CommentResponse> replies) {
        return new CommentResponse(
                c.getId(),
                c.getRoom().getId(),
                c.getUser().getId(),
                c.getUser().getName(),
                c.getUser().getAvatarUrl(),
                c.getParentComment() != null ? c.getParentComment().getId() : null,
                c.getContent(),
                viewerId != null && c.getUser().getId().equals(viewerId),
                authorRole,
                c.getCreatedAt(),
                c.getUpdatedAt(),
                replies
        );
    }
}
