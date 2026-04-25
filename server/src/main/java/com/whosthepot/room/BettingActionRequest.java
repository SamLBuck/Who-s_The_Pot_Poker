package com.whosthepot.room;

import com.whosthepot.game.BettingAction;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record BettingActionRequest(
        @NotBlank String playerId,
        @NotNull BettingAction action,
        int amount
) {
}
