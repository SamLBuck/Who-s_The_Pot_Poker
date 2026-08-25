package com.whosthepot.room;

import com.whosthepot.game.BettingAction;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record BettingActionRequest(
        @NotBlank String playerId,
        @NotBlank String handId,
        @NotNull Long actionVersion,
        @NotNull BettingAction action,
        int amount
) {
}
