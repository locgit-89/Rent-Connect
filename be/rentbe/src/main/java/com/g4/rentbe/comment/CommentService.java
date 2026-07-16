package com.g4.rentbe.comment;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.contract.ContractRepository;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomService;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * H3/H24 - chi chu nha cua phong hoac khach da/dang co hop dong voi phong do
 * moi duoc binh luan (xem CLAUDE.md goc). H24B/H24C/H24D - sua/xoa/tra loi.
 */
@Service
@RequiredArgsConstructor
public class CommentService {

    private final CommentRepository commentRepository;
    private final ContractRepository contractRepository;
    private final RoomService roomService;
    private final UserService userService;

    public boolean canComment(Long userId, Room room) {
        if (userId == null) {
            return false;
        }
        if (room.getOwner().getId().equals(userId)) {
            return true;
        }
        return contractRepository.existsByRoomIdAndTenantId(room.getId(), userId);
    }

    /** Loi 4 - nhan "Chủ nhà"/"Khách đã thuê" canh ten nguoi viet nhan xet. */
    public String authorRole(Long roomId, Long ownerId, Long authorId) {
        if (authorId.equals(ownerId)) {
            return "OWNER";
        }
        if (contractRepository.existsByRoomIdAndTenantId(roomId, authorId)) {
            return "TENANT";
        }
        return null;
    }

    public Comment create(Long userId, Long roomId, CommentRequest request) {
        Room room = roomService.getEntity(roomId);
        if (!canComment(userId, room)) {
            throw ApiException.forbidden("Bạn cần là chủ nhà hoặc đã từng ở phòng này mới được bình luận");
        }
        User user = userService.getById(userId);

        Comment parent = null;
        if (request.parentCommentId() != null) {
            parent = commentRepository.findById(request.parentCommentId())
                    .orElseThrow(() -> ApiException.notFound("Không tìm thấy nhận xét để trả lời"));
            if (!parent.getRoom().getId().equals(roomId)) {
                throw ApiException.badRequest("Nhận xét không thuộc phòng này");
            }
            if (parent.getParentComment() != null) {
                throw ApiException.badRequest("Chỉ được trả lời vào nhận xét gốc");
            }
        }

        return commentRepository.save(Comment.builder()
                .room(room)
                .user(user)
                .parentComment(parent)
                .content(request.content())
                .build());
    }

    /** H24B - sua nhan xet cua chinh minh. */
    public Comment update(Long userId, Long commentId, String content) {
        Comment comment = getOwnedNonDeleted(userId, commentId);
        comment.setContent(content);
        return commentRepository.save(comment);
    }

    /** H24B - xoa ngay, khong can xac nhan lai. */
    public void delete(Long userId, Long commentId) {
        Comment comment = getOwnedNonDeleted(userId, commentId);
        comment.setDeleted(true);
        commentRepository.save(comment);
    }

    @Transactional(readOnly = true)
    public List<CommentResponse> listForRoom(Long roomId, Long viewerId) {
        return commentRepository.findByRoomIdAndParentCommentIsNullOrderByCreatedAtAsc(roomId).stream()
                .filter(c -> !c.isDeleted())
                .map(c -> CommentResponse.from(c, viewerId, roleOf(c), repliesOf(c.getId(), viewerId)))
                .toList();
    }

    private List<CommentResponse> repliesOf(Long parentId, Long viewerId) {
        return commentRepository.findByParentCommentIdOrderByCreatedAtAsc(parentId).stream()
                .filter(c -> !c.isDeleted())
                .map(c -> CommentResponse.from(c, viewerId, roleOf(c), List.of()))
                .toList();
    }

    private String roleOf(Comment c) {
        return authorRole(c.getRoom().getId(), c.getRoom().getOwner().getId(), c.getUser().getId());
    }

    private Comment getOwnedNonDeleted(Long userId, Long commentId) {
        Comment comment = commentRepository.findById(commentId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy nhận xét"));
        if (comment.isDeleted()) {
            throw ApiException.badRequest("Nhận xét này đã bị xóa");
        }
        if (!comment.getUser().getId().equals(userId)) {
            throw ApiException.forbidden("Bạn chỉ được sửa/xóa nhận xét của chính mình");
        }
        return comment;
    }
}
