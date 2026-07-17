package com.g4.rentbe.rating;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.contract.ContractRepository;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomService;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Optional;

@Service
@RequiredArgsConstructor
public class RatingService {

    private final RatingRepository ratingRepository;
    private final RoomService roomService;
    private final UserService userService;
    private final ContractRepository contractRepository;

    /**
     * H22 - danh gia sao. Chu nha khong duoc tu danh gia phong cua minh (bo
     * sung 06/07/2026). Yeu cau 5 (2026-07-12, sua loi): chi ai da/dang o
     * (co hop dong voi phong nay, bat ky trang thai nao) hoac chu nha moi
     * duoc danh gia - truoc day thieu check nay, bat ky user dang nhap nao
     * cung danh gia duoc du chua tung thue. Dung chung 1 query voi
     * CommentService.canComment (khong loc theo status, dung nghia "da va
     * dang o").
     */
    public RatingSummary rate(Long userId, Long roomId, short stars) {
        Room room = roomService.getEntity(roomId);
        if (room.getOwner().getId().equals(userId)) {
            throw ApiException.forbidden("Bạn không thể tự đánh giá phòng của chính mình");
        }
        if (!contractRepository.existsByRoomIdAndTenantId(roomId, userId)) {
            throw ApiException.forbidden("Bạn cần đã hoặc đang thuê phòng này mới được đánh giá");
        }
        User user = userService.getById(userId);
        Rating rating = ratingRepository.findByRoomIdAndUserId(roomId, userId)
                .orElseGet(() -> Rating.builder().room(room).user(user).build());
        rating.setStars(stars);
        ratingRepository.save(rating);
        return summary(roomId, userId);
    }

    public RatingSummary summary(Long roomId, Long viewerId) {
        List<Rating> ratings = ratingRepository.findByRoomId(roomId);
        double avg = ratings.stream().mapToInt(Rating::getStars).average().orElse(0);
        Short myStars = viewerId == null ? null
                : ratingRepository.findByRoomIdAndUserId(roomId, viewerId).map(Rating::getStars).orElse(null);
        return new RatingSummary(avg, ratings.size(), myStars);
    }
}
