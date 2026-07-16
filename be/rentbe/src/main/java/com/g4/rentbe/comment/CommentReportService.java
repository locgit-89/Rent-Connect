package com.g4.rentbe.comment;

import com.g4.rentbe.common.exception.ApiException;
import com.g4.rentbe.user.User;
import com.g4.rentbe.user.UserService;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

/** H24C/H24D - bao cao nhan xet vi pham cua nguoi khac cho Admin kiem duyet. */
@Service
@RequiredArgsConstructor
public class CommentReportService {

    private final CommentReportRepository commentReportRepository;
    private final CommentRepository commentRepository;
    private final UserService userService;

    public void report(Long reporterId, Long commentId, String reason) {
        Comment comment = commentRepository.findById(commentId)
                .orElseThrow(() -> ApiException.notFound("Không tìm thấy nhận xét"));
        User reporter = userService.getById(reporterId);
        commentReportRepository.save(CommentReport.builder()
                .comment(comment)
                .reporter(reporter)
                .reason(reason)
                .build());
    }
}
