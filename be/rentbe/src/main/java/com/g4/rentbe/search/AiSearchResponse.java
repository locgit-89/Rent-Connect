package com.g4.rentbe.search;

import com.g4.rentbe.room.RoomResponse;

/**
 * H10 - ket qua tim kiem bang AI.
 * matched=true: tim thay phong phu hop trong khu vuc dang xem -> FE highlight
 * mau xanh + can giua ban do vao phong do.
 * matched=false, nearby=true: khong co trong khu vuc nay nhung tim thay 1
 * phong phu hop o xa hon -> FE hien popup [message] roi highlight + can
 * giua vao [room] duoc goi y.
 * matched=false, nearby=false: khong tim thay phong nao phu hop ca -> FE
 * chi hien [message].
 */
public record AiSearchResponse(
        boolean matched,
        boolean nearby,
        String message,
        RoomResponse room
) {
}
