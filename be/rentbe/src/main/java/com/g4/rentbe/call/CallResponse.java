package com.g4.rentbe.call;

import com.g4.rentbe.common.enums.CallStatus;

import java.time.Instant;

public record CallResponse(Long id, Long callerId, String callerName, Long receiverId, String receiverName,
                            CallStatus status, Instant startedAt, Instant endedAt, int durationSeconds) {

    public static CallResponse from(Call c) {
        return new CallResponse(c.getId(), c.getCaller().getId(), c.getCaller().getName(),
                c.getReceiver().getId(), c.getReceiver().getName(), c.getStatus(),
                c.getStartedAt(), c.getEndedAt(), c.getDurationSeconds());
    }
}
