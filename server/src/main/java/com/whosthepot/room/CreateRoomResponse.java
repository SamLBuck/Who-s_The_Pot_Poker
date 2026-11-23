package com.whosthepot.room;

public record CreateRoomResponse(String roomCode, String administratorId, PublicRoomView room) {
    @Override
    public String toString() {
        return "CreateRoomResponse[roomCode=" + roomCode + ", administratorId=REDACTED]";
    }
}
