package com.whosthepot.game;

import java.util.List;

public record PrivatePlayerState(
        String roomCode,
        String playerId,
        List<Card> holeCards,
        List<Card> communityCards,
        String street,
        int chips,
        int streetBet,
        int amountToCall,
        boolean folded,
        boolean acting,
        int pot,
        boolean handComplete
) {
}
