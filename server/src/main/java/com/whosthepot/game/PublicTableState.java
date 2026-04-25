package com.whosthepot.game;

import java.util.List;

public record PublicTableState(
        String roomCode,
        List<PublicPlayerGameState> players,
        List<Card> communityCards,
        String street,
        String dealerButtonPlayerId,
        String currentTurnPlayerId,
        int smallBlind,
        int bigBlind,
        int currentBet,
        int pot,
        boolean handComplete,
        String winnerPlayerId,
        List<String> winnerPlayerIds,
        String winnerSummary,
        String limitation
) {
}
