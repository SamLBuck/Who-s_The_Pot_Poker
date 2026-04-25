package com.whosthepot.room;

public record CreateRoomResponse(String roomCode, String playerId, PublicRoomView room) {
}
