package com.g4.rentbe.report;

import com.g4.rentbe.room.Room;
import com.g4.rentbe.room.RoomService;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** H14B - bao cao phong vi pham (hinh phan cam, bao luc, vi pham phap luat...) cho Admin kiem tra. */
@Service
@RequiredArgsConstructor
public class RoomReportService {

    private final RoomReportRepository roomReportRepository;
    private final RoomService roomService;
    private final UserService userService;

    public void report(Long reporterId, Long roomId, String reason) {
        Room room = roomService.getEntity(roomId);
        User reporter = userService.getById(reporterId);
        roomReportRepository.save(RoomReport.builder()
                .room(room)
                .reporter(reporter)
                .reason(reason)
                .build());
    }
}
