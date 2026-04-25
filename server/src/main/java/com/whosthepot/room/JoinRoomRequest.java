package com.whosthepot.room;

import jakarta.validation.constraints.NotBlank;

public record JoinRoomRequest(@NotBlank String roomCode, @NotBlank String playerName) {
}
