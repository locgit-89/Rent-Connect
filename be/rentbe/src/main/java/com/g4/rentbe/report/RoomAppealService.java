package com.g4.rentbe.report;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomRepository;
import com.g4.rentbe.user.User;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class RoomAppealService {

    private final RoomAppealRepository roomAppealRepository;
    private final RoomRepository roomRepository;

    @Transactional
    public RoomAppealResponse submit(User owner, Long roomId, RoomAppealRequest request) {
        Room room = roomRepository.findById(roomId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy phòng"));
        if (!room.getOwner().getId().equals(owner.getId())) {
            throw ApiException.forbidden("Đây không phải phòng của bạn");
        }
        RoomAppeal appeal = RoomAppeal.builder()
                .room(room)
                .owner(owner)
                .content(request.content().trim())
                .imageUrl(request.imageUrl())
                .build();
        return RoomAppealResponse.from(roomAppealRepository.save(appeal));
    }

    @Transactional(readOnly = true)
    public List<RoomAppealResponse> adminList() {
        return roomAppealRepository.findAllWithDetailsOrderByCreatedAtDesc().stream()
                .map(RoomAppealResponse::from)
                .toList();
    }
}
