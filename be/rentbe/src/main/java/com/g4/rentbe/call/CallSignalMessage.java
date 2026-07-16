package com.g4.rentbe.call;

/**
 * Ban tin signaling WebRTC (H21/H35) chuyen tiep nguyen ven qua STOMP:
 * type: "offer" | "answer" | "ice-candidate" | "hangup". data: SDP hoac ICE candidate (JSON tu flutter_webrtc).
 */
public record CallSignalMessage(Long callId, Long toUserId, Long fromUserId, String type, Object data) {
}
