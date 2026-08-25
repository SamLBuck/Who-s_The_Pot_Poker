package com.whosthepot.game;

import java.util.List;

public record HandResult(
        String completionReason,
        List<Award> awards,
        String summary,
        List<Card> communityCards,
        List<RevealedHand> revealedHands
) {
    public record Award(String playerId, int chips) {}
    public record RevealedHand(String playerId, List<Card> holeCards, String handDescription) {}
}
