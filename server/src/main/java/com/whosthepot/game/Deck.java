package com.whosthepot.game;

import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class Deck {
    private final List<Card> cards;

    private Deck(List<Card> cards) {
        this.cards = cards;
    }

    public static Deck shuffled(SecureRandom random) {
        List<Card> cards = new ArrayList<>();
        for (Card.Suit suit : Card.Suit.values()) {
            for (Card.Rank rank : Card.Rank.values()) {
                cards.add(new Card(rank, suit));
            }
        }
        Collections.shuffle(cards, random);
        return new Deck(cards);
    }

    static Deck stacked(List<Card> dealOrder) {
        List<Card> cards = new ArrayList<>(dealOrder);
        Collections.reverse(cards);
        return new Deck(cards);
    }

    public Card dealOne() {
        if (cards.isEmpty()) {
            throw new IllegalStateException("Deck is empty.");
        }
        return cards.removeLast();
    }
}
