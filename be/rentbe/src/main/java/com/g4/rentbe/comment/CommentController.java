package com.g4.rentbe.comment;

import com.g4.rentbe.common.dto.ApiResponse;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomService;
import com.g4.rentbe.security.CurrentUserProvider;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequiredArgsConstructor
public class CommentController {

    private final CommentService commentService;
    private final CurrentUserProvider currentUserProvider;
    private final RoomService roomService;

    /** H3 - danh sach binh luan, doc duoc khong can dang nhap. */
    @GetMapping("/api/rooms/{roomId}/comments")
    public ApiResponse<List<CommentResponse>> list(@PathVariable Long roomId) {
        return ApiResponse.ok(commentService.listForRoom(roomId, currentUserProvider.getUserIdOrNull()));
    }

    /** H24 - dang binh luan hoac tra loi (parentCommentId). */
    @PostMapping("/api/rooms/{roomId}/comments")
    public ApiResponse<CommentResponse> create(@PathVariable Long roomId, @Valid @RequestBody CommentRequest request) {
        Long userId = currentUserProvider.getUserId();
        Comment comment = commentService.create(userId, roomId, request);
        String role = commentService.authorRole(roomId, comment.getRoom().getOwner().getId(), userId);
        return ApiResponse.ok(CommentResponse.from(comment, userId, role, List.of()));
    }

    /** H24B - sua nhan xet cua chinh minh. */
    @PutMapping("/api/comments/{commentId}")
    public ApiResponse<CommentResponse> update(@PathVariable Long commentId, @Valid @RequestBody CommentRequest request) {
        Long userId = currentUserProvider.getUserId();
        Comment comment = commentService.update(userId, commentId, request.content());
        String role = commentService.authorRole(comment.getRoom().getId(), comment.getRoom().getOwner().getId(), userId);
        return ApiResponse.ok(CommentResponse.from(comment, userId, role, List.of()));
    }

    /** H24B - xoa ngay khong can xac nhan. */
    @DeleteMapping("/api/comments/{commentId}")
    public ApiResponse<Void> delete(@PathVariable Long commentId) {
        commentService.delete(currentUserProvider.getUserId(), commentId);
        return ApiResponse.ok("Đã xóa nhận xét", null);
    }

    /** Loi 7 - FE tu kiem tra de an/hien o nhap thay vi de nguoi dung bam Gui roi moi bao loi. */
    @GetMapping("/api/rooms/{roomId}/can-comment")
    public ApiResponse<Boolean> canComment(@PathVariable Long roomId) {
        Long userId = currentUserProvider.getUserIdOrNull();
        Room room = roomService.getEntity(roomId);
        return ApiResponse.ok(commentService.canComment(userId, room));
    }
}
