package com.whosthepot.room;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record JoinRoomRequest(@NotBlank @Size(max = 6) String roomCode,
                              @NotBlank @Size(max = 40) String playerName) {
}
