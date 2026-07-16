package com.g4.rentbe.comment;

import jakarta.validation.constraints.NotBlank;

public record ReportRequest(@NotBlank(message = "Vui lòng mô tả nội dung vi phạm") String reason) {
}
