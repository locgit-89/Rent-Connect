package com.g4.rentbe.comment;

import jakarta.validation.constraints.NotBlank;

public record CommentRequest(@NotBlank(message = "Nội dung không được để trống") String content, Long parentCommentId) {
}
