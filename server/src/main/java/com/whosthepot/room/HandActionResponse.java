package com.whosthepot.room;

public record HandActionResponse(String roomCode, String handId, long acceptedActionVersion, String action) {
}
