package com.whosthepot.game;

import java.util.ArrayList;
import java.util.List;

public class PlayerGameState {
    private final String playerId;
    private final List<Card> holeCards = new ArrayList<>();
    private int stack;
    private int streetBet;
    private int totalCommitted;
    private boolean folded;
    private boolean acted;

    public PlayerGameState(String playerId, int stack) {
        this.playerId = playerId;
        this.stack = stack;
    }

    public String playerId() {
        return playerId;
    }

    public List<Card> holeCards() {
        return holeCards;
    }

    public int stack() {
        return stack;
    }

    public int streetBet() {
        return streetBet;
    }

    public int totalCommitted() {
        return totalCommitted;
    }

    public boolean folded() {
        return folded;
    }

    public boolean acted() {
        return acted;
    }

    public void addHoleCard(Card card) {
        holeCards.add(card);
    }

    public void commitChips(int chips) {
        if (chips <= 0) {
            return;
        }
        if (chips >= stack) {
            throw new IllegalArgumentException("All-in and side pots are not supported yet.");
        }
        stack -= chips;
        streetBet += chips;
        totalCommitted += chips;
    }

    public void awardChips(int chips) {
        if (chips <= 0) {
            return;
        }
        stack += chips;
    }

    public void fold() {
        folded = true;
        acted = true;
    }

    public void markActed() {
        acted = true;
    }

    public void resetForNextStreet() {
        streetBet = 0;
        acted = folded;
    }

    public void clearAction() {
        acted = folded;
    }
}
