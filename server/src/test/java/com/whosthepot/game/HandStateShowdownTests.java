package com.whosthepot.game;

import static com.whosthepot.game.BettingAction.CALL;
import static com.whosthepot.game.BettingAction.CHECK;
import static com.whosthepot.game.Card.Rank.ACE;
import static com.whosthepot.game.Card.Rank.EIGHT;
import static com.whosthepot.game.Card.Rank.FOUR;
import static com.whosthepot.game.Card.Rank.KING;
import static com.whosthepot.game.Card.Rank.NINE;
import static com.whosthepot.game.Card.Rank.SEVEN;
import static com.whosthepot.game.Card.Rank.THREE;
import static com.whosthepot.game.Card.Rank.TWO;
import static com.whosthepot.game.Card.Suit.CLUBS;
import static com.whosthepot.game.Card.Suit.DIAMONDS;
import static com.whosthepot.game.Card.Suit.HEARTS;
import static com.whosthepot.game.Card.Suit.SPADES;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.whosthepot.room.PlayerSeat;
import java.util.List;
import java.util.ArrayList;
import java.util.Set;
import org.junit.jupiter.api.Test;

class HandStateShowdownTests {
    @Test
    void showdownAwardsWholePotToBestFiveCardHand() {
        HandState hand = startHeadsUpHand(List.of(
                c(ACE, SPADES), c(KING, CLUBS),
                c(ACE, HEARTS), c(KING, DIAMONDS),
                c(TWO, CLUBS), c(THREE, DIAMONDS), c(FOUR, HEARTS), c(EIGHT, SPADES), c(NINE, CLUBS)
        ));

        checkDownToShowdown(hand);

        assertThat(hand.handComplete()).isTrue();
        assertThat(hand.player("p1").stack()).isEqualTo(1010);
        assertThat(hand.player("p2").stack()).isEqualTo(990);
        assertThat(hand.pot()).isZero();
        assertThat(hand.publicTableState("ROOM").winnerPlayerIds()).containsExactly("p1");
        assertThat(hand.publicTableState("ROOM").winnerSummary()).contains("Ava wins 20 chips");
    }

    @Test
    void tiedShowdownSplitsThePot() {
        HandState hand = startHeadsUpHand(List.of(
                c(ACE, SPADES), c(ACE, CLUBS),
                c(KING, HEARTS), c(KING, DIAMONDS),
                c(TWO, CLUBS), c(THREE, DIAMONDS), c(FOUR, HEARTS), c(EIGHT, SPADES), c(NINE, CLUBS)
        ));

        checkDownToShowdown(hand);

        assertThat(hand.player("p1").stack()).isEqualTo(1000);
        assertThat(hand.player("p2").stack()).isEqualTo(1000);
        assertThat(hand.publicTableState("ROOM").winnerPlayerIds()).containsExactly("p1", "p2");
        assertThat(hand.publicTableState("ROOM").winnerSummary()).contains("split 20 chips");
    }

    @Test
    void completesAtLeastOneHundredDeterministicRepresentativeHandsAcrossEveryCategory() {
        List<List<Card>> categoryDeals = categoryDeals();
        Set<PokerHandRank.Category> observed = new java.util.HashSet<>();
        PokerHandEvaluator evaluator = new PokerHandEvaluator();
        int completed = 0;
        for (int iteration = 0; iteration < 12; iteration++) {
            for (List<Card> deal : categoryDeals) {
                HandState hand = startHeadsUpHand(deal);
                checkDownToShowdown(hand);
                assertThat(hand.handComplete()).isTrue();
                assertThat(hand.pot()).isZero();
                assertThat(hand.player("p1").stack() + hand.player("p2").stack()).isEqualTo(2000);
                observed.add(evaluator.bestOfSeven(List.of(
                        deal.get(0), deal.get(2), deal.get(4), deal.get(5), deal.get(6), deal.get(7), deal.get(8)
                )).category());
                completed++;
            }
        }
        assertThat(completed).isGreaterThanOrEqualTo(100);
        assertThat(observed).containsExactlyInAnyOrder(PokerHandRank.Category.values());
    }

    @Test
    void tiedPotAwardsOddChipClockwiseFromDealerAndCannotBeAwardedAgain() {
        List<Card> deal = List.of(
                c(TWO, CLUBS), c(THREE, CLUBS), c(FOUR, CLUBS),
                c(TWO, DIAMONDS), c(THREE, DIAMONDS), c(FOUR, DIAMONDS),
                c(ACE, HEARTS), c(KING, HEARTS), c(Card.Rank.QUEEN, HEARTS), c(Card.Rank.JACK, HEARTS), c(Card.Rank.TEN, HEARTS)
        );
        HandState hand = HandState.start(List.of(
                new PlayerSeat("p1", "Ava", 1000), new PlayerSeat("p2", "Ben", 1000),
                new PlayerSeat("p3", "Cam", 1000)), Deck.stacked(deal), 0);
        hand.act("p1", CALL, 0);
        hand.act("p2", BettingAction.FOLD, 0);
        hand.act("p3", CHECK, 0);
        for (int street = 0; street < 3; street++) {
            hand.act("p3", CHECK, 0);
            hand.act("p1", CHECK, 0);
        }
        assertThat(hand.handComplete()).isTrue();
        assertThat(hand.publicTableState("ROOM").result().awards())
                .extracting(HandResult.Award::chips).containsExactly(12, 13);
        int total = hand.player("p1").stack() + hand.player("p2").stack() + hand.player("p3").stack();
        assertThatThrownBy(() -> hand.act("p1", CHECK, 0)).isInstanceOf(IllegalStateException.class);
        assertThat(hand.player("p1").stack() + hand.player("p2").stack() + hand.player("p3").stack()).isEqualTo(total);
    }

    private List<List<Card>> categoryDeals() {
        List<List<Card>> deals = new ArrayList<>();
        deals.add(deal(c(ACE, SPADES), c(KING, DIAMONDS), c(Card.Rank.QUEEN, CLUBS), c(Card.Rank.JACK, CLUBS),
                c(NINE, HEARTS), c(SEVEN, CLUBS), c(FOUR, DIAMONDS), c(THREE, SPADES), c(TWO, HEARTS)));
        deals.add(deal(c(ACE, SPADES), c(ACE, HEARTS), c(KING, CLUBS), c(Card.Rank.QUEEN, DIAMONDS),
                c(NINE, HEARTS), c(SEVEN, CLUBS), c(FOUR, DIAMONDS), c(THREE, SPADES), c(TWO, HEARTS)));
        deals.add(deal(c(ACE, SPADES), c(ACE, HEARTS), c(Card.Rank.QUEEN, CLUBS), c(Card.Rank.JACK, DIAMONDS),
                c(KING, DIAMONDS), c(KING, CLUBS), c(NINE, HEARTS), c(SEVEN, CLUBS), c(TWO, DIAMONDS)));
        deals.add(deal(c(ACE, SPADES), c(ACE, HEARTS), c(Card.Rank.QUEEN, CLUBS), c(Card.Rank.JACK, DIAMONDS),
                c(ACE, CLUBS), c(KING, DIAMONDS), c(NINE, HEARTS), c(SEVEN, CLUBS), c(TWO, DIAMONDS)));
        deals.add(deal(c(Card.Rank.SIX, SPADES), c(Card.Rank.FIVE, HEARTS), c(ACE, CLUBS), c(KING, DIAMONDS),
                c(FOUR, CLUBS), c(THREE, DIAMONDS), c(TWO, HEARTS), c(KING, CLUBS), c(NINE, DIAMONDS)));
        deals.add(deal(c(ACE, HEARTS), c(KING, HEARTS), c(Card.Rank.QUEEN, CLUBS), c(Card.Rank.JACK, DIAMONDS),
                c(NINE, HEARTS), c(SEVEN, HEARTS), c(THREE, HEARTS), c(FOUR, CLUBS), c(TWO, DIAMONDS)));
        deals.add(deal(c(ACE, SPADES), c(ACE, HEARTS), c(Card.Rank.QUEEN, CLUBS), c(Card.Rank.JACK, DIAMONDS),
                c(ACE, CLUBS), c(KING, DIAMONDS), c(KING, HEARTS), c(FOUR, CLUBS), c(TWO, DIAMONDS)));
        deals.add(deal(c(ACE, SPADES), c(ACE, HEARTS), c(Card.Rank.QUEEN, CLUBS), c(Card.Rank.JACK, DIAMONDS),
                c(ACE, CLUBS), c(ACE, DIAMONDS), c(KING, HEARTS), c(FOUR, CLUBS), c(TWO, DIAMONDS)));
        deals.add(deal(c(NINE, HEARTS), c(EIGHT, HEARTS), c(ACE, CLUBS), c(KING, DIAMONDS),
                c(SEVEN, HEARTS), c(Card.Rank.SIX, HEARTS), c(Card.Rank.FIVE, HEARTS), c(FOUR, CLUBS), c(TWO, DIAMONDS)));
        return deals;
    }

    private List<Card> deal(Card p1a, Card p1b, Card p2a, Card p2b, Card... board) {
        List<Card> cards = new ArrayList<>(List.of(p1a, p2a, p1b, p2b));
        cards.addAll(List.of(board));
        return cards;
    }

    private HandState startHeadsUpHand(List<Card> dealOrder) {
        return HandState.start(
                List.of(
                        new PlayerSeat("p1", "Ava", 1000),
                        new PlayerSeat("p2", "Ben", 1000)
                ),
                Deck.stacked(dealOrder),
                0
        );
    }

    private void checkDownToShowdown(HandState hand) {
        hand.act("p1", CALL, 0);
        hand.act("p2", CHECK, 0);
        hand.act("p2", CHECK, 0);
        hand.act("p1", CHECK, 0);
        hand.act("p2", CHECK, 0);
        hand.act("p1", CHECK, 0);
        hand.act("p2", CHECK, 0);
        hand.act("p1", CHECK, 0);
    }

    private Card c(Card.Rank rank, Card.Suit suit) {
        return new Card(rank, suit);
    }
}
