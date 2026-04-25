package com.whosthepot.game;

public record PublicPlayerGameState(
        String id,
        String name,
        int chips,
        int streetBet,
        int totalCommitted,
        boolean folded,
        boolean acting
) {
}
