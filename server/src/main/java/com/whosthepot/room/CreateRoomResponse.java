package com.whosthepot.room;

public record CreateRoomResponse(String roomCode, String administratorId, PublicRoomView room) {
}
