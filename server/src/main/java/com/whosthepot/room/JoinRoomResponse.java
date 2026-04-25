package com.whosthepot.room;

public record JoinRoomResponse(String roomCode, String playerId, PublicRoomView room) {
}
