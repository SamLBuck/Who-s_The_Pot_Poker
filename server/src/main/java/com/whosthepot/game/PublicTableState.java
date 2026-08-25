package com.whosthepot.game;

import java.util.List;

public record PublicTableState(
        String roomCode,
        String handId,
        long actionVersion,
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
        String limitation,
        HandResult result
) {
    public PublicTableState(String roomCode, List<PublicPlayerGameState> players, List<Card> communityCards,
            String street, String dealerButtonPlayerId, String currentTurnPlayerId, int smallBlind, int bigBlind,
            int currentBet, int pot, boolean handComplete, String winnerPlayerId, List<String> winnerPlayerIds,
            String winnerSummary, String limitation) {
        this(roomCode, "legacy", 0, players, communityCards, street, dealerButtonPlayerId, currentTurnPlayerId,
                smallBlind, bigBlind, currentBet, pot, handComplete, winnerPlayerId, winnerPlayerIds, winnerSummary,
                limitation, null);
    }
}
