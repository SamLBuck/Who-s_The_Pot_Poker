package com.whosthepot.game;

import static com.whosthepot.game.Card.Rank.ACE;
import static com.whosthepot.game.Card.Rank.EIGHT;
import static com.whosthepot.game.Card.Rank.FIVE;
import static com.whosthepot.game.Card.Rank.FOUR;
import static com.whosthepot.game.Card.Rank.JACK;
import static com.whosthepot.game.Card.Rank.KING;
import static com.whosthepot.game.Card.Rank.NINE;
import static com.whosthepot.game.Card.Rank.QUEEN;
import static com.whosthepot.game.Card.Rank.SEVEN;
import static com.whosthepot.game.Card.Rank.SIX;
import static com.whosthepot.game.Card.Rank.TEN;
import static com.whosthepot.game.Card.Rank.THREE;
import static com.whosthepot.game.Card.Rank.TWO;
import static com.whosthepot.game.Card.Suit.CLUBS;
import static com.whosthepot.game.Card.Suit.DIAMONDS;
import static com.whosthepot.game.Card.Suit.HEARTS;
import static com.whosthepot.game.Card.Suit.SPADES;
import static com.whosthepot.game.PokerHandRank.Category.FLUSH;
import static com.whosthepot.game.PokerHandRank.Category.FOUR_OF_A_KIND;
import static com.whosthepot.game.PokerHandRank.Category.FULL_HOUSE;
import static com.whosthepot.game.PokerHandRank.Category.HIGH_CARD;
import static com.whosthepot.game.PokerHandRank.Category.ONE_PAIR;
import static com.whosthepot.game.PokerHandRank.Category.STRAIGHT;
import static com.whosthepot.game.PokerHandRank.Category.STRAIGHT_FLUSH;
import static com.whosthepot.game.PokerHandRank.Category.THREE_OF_A_KIND;
import static com.whosthepot.game.PokerHandRank.Category.TWO_PAIR;
import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Test;

class PokerHandEvaluatorTests {
    private final PokerHandEvaluator evaluator = new PokerHandEvaluator();

    @Test
    void evaluatesEveryHandRankingFromSevenCards() {
        assertThat(rank(c(ACE, SPADES), c(KING, HEARTS), c(QUEEN, CLUBS), c(NINE, DIAMONDS), c(SEVEN, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(HIGH_CARD);
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(QUEEN, CLUBS), c(NINE, DIAMONDS), c(SEVEN, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(ONE_PAIR);
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(QUEEN, CLUBS), c(QUEEN, DIAMONDS), c(SEVEN, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(TWO_PAIR);
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(ACE, CLUBS), c(QUEEN, DIAMONDS), c(SEVEN, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(THREE_OF_A_KIND);
        assertThat(rank(c(SIX, SPADES), c(FIVE, HEARTS), c(FOUR, CLUBS), c(THREE, DIAMONDS), c(TWO, HEARTS),
                c(KING, CLUBS), c(NINE, DIAMONDS)).category()).isEqualTo(STRAIGHT);
        assertThat(rank(c(ACE, HEARTS), c(KING, HEARTS), c(NINE, HEARTS), c(SEVEN, HEARTS), c(THREE, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(FLUSH);
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(ACE, CLUBS), c(KING, DIAMONDS), c(KING, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(FULL_HOUSE);
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(ACE, CLUBS), c(ACE, DIAMONDS), c(KING, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(FOUR_OF_A_KIND);
        assertThat(rank(c(NINE, HEARTS), c(EIGHT, HEARTS), c(SEVEN, HEARTS), c(SIX, HEARTS), c(FIVE, HEARTS),
                c(ACE, CLUBS), c(TWO, DIAMONDS)).category()).isEqualTo(STRAIGHT_FLUSH);
    }

    @Test
    void comparesCommonTiebreakers() {
        assertThat(rank(c(ACE, SPADES), c(KING, HEARTS), c(QUEEN, CLUBS), c(NINE, DIAMONDS), c(SEVEN, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, HEARTS), c(KING, CLUBS), c(QUEEN, DIAMONDS), c(NINE, HEARTS),
                        c(SIX, CLUBS), c(FOUR, DIAMONDS), c(TWO, CLUBS)));
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(KING, CLUBS), c(QUEEN, DIAMONDS), c(NINE, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, CLUBS), c(ACE, DIAMONDS), c(KING, HEARTS), c(QUEEN, CLUBS),
                        c(EIGHT, HEARTS), c(FOUR, DIAMONDS), c(TWO, CLUBS)));
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(KING, CLUBS), c(KING, DIAMONDS), c(NINE, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, CLUBS), c(ACE, DIAMONDS), c(KING, HEARTS), c(KING, SPADES),
                        c(EIGHT, HEARTS), c(FOUR, DIAMONDS), c(TWO, CLUBS)));
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(ACE, CLUBS), c(KING, DIAMONDS), c(NINE, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, DIAMONDS), c(ACE, CLUBS), c(ACE, HEARTS), c(QUEEN, SPADES),
                        c(NINE, CLUBS), c(FOUR, DIAMONDS), c(TWO, CLUBS)));
        assertThat(rank(c(SIX, SPADES), c(FIVE, HEARTS), c(FOUR, CLUBS), c(THREE, DIAMONDS), c(TWO, HEARTS),
                c(KING, CLUBS), c(NINE, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, SPADES), c(FIVE, CLUBS), c(FOUR, HEARTS), c(THREE, CLUBS),
                        c(TWO, DIAMONDS), c(KING, HEARTS), c(NINE, CLUBS)));
        assertThat(rank(c(ACE, HEARTS), c(KING, HEARTS), c(NINE, HEARTS), c(SEVEN, HEARTS), c(THREE, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, CLUBS), c(QUEEN, CLUBS), c(NINE, CLUBS), c(SEVEN, CLUBS),
                        c(THREE, CLUBS), c(FOUR, DIAMONDS), c(TWO, HEARTS)));
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(ACE, CLUBS), c(KING, DIAMONDS), c(KING, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, DIAMONDS), c(ACE, CLUBS), c(ACE, HEARTS), c(QUEEN, SPADES),
                        c(QUEEN, CLUBS), c(FOUR, DIAMONDS), c(TWO, CLUBS)));
        assertThat(rank(c(ACE, SPADES), c(ACE, HEARTS), c(ACE, CLUBS), c(ACE, DIAMONDS), c(KING, HEARTS),
                c(FOUR, CLUBS), c(TWO, DIAMONDS)))
                .isGreaterThan(rank(c(ACE, CLUBS), c(ACE, DIAMONDS), c(ACE, HEARTS), c(ACE, SPADES),
                        c(QUEEN, CLUBS), c(FOUR, DIAMONDS), c(TWO, CLUBS)));
    }

    private PokerHandRank rank(Card... cards) {
        return evaluator.bestOfSeven(List.of(cards));
    }

    private Card c(Card.Rank rank, Card.Suit suit) {
        return new Card(rank, suit);
    }
}
