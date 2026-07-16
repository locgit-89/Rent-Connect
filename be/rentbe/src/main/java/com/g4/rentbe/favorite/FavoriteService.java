package com.g4.rentbe.favorite;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomResponse;
import com.g4.rentbe.room.RoomService;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class FavoriteService {

    private final FavoriteRepository favoriteRepository;
    private final RoomService roomService;
    private final UserService userService;

    /** H23 - them yeu thich. Chu nha khong duoc tu them phong cua minh (bo sung 06/07/2026). */
    public void add(Long userId, Long roomId) {
        Room room = roomService.getEntity(roomId);
        if (room.getOwner().getId().equals(userId)) {
            throw ApiException.forbidden("Bạn không thể yêu thích phòng của chính mình");
        }
        if (favoriteRepository.existsByUserIdAndRoomId(userId, roomId)) {
            return;
        }
        User user = userService.getById(userId);
        favoriteRepository.save(Favorite.builder().user(user).room(room).build());
    }

    /** H15 - bam trai tim mau vang de bo yeu thich. */
    @Transactional
    public void remove(Long userId, Long roomId) {
        favoriteRepository.deleteByUserIdAndRoomId(userId, roomId);
    }

    @Transactional(readOnly = true)
    public List<RoomResponse> list(Long userId) {
        return favoriteRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .map(f -> roomService.toResponse(f.getRoom(), userId, null, null))
                .toList();
    }
}
