package com.whosthepot.game;

import java.util.List;

public record PrivatePlayerState(
        String roomCode,
        String playerId,
        String handId,
        long actionVersion,
        List<Card> holeCards,
        List<Card> communityCards,
        String street,
        int chips,
        int streetBet,
        int amountToCall,
        boolean folded,
        boolean acting,
        int pot,
        boolean handComplete,
        ActionOpportunity actionOpportunity,
        HandResult result
) {
    public PrivatePlayerState(String roomCode, String playerId, List<Card> holeCards, List<Card> communityCards,
            String street, int chips, int streetBet, int amountToCall, boolean folded, boolean acting, int pot,
            boolean handComplete) {
        this(roomCode, playerId, "legacy", 0, holeCards, communityCards, street, chips, streetBet, amountToCall,
                folded, acting, pot, handComplete, null, null);
    }
}
