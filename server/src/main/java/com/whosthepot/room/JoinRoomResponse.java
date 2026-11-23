package com.whosthepot.room;

public record JoinRoomResponse(String roomCode, String playerId, String playerToken, PublicRoomView room) {
    @Override
    public String toString() {
        return "JoinRoomResponse[roomCode=" + roomCode + ", playerId=" + playerId + ", playerToken=REDACTED]";
    }
}
