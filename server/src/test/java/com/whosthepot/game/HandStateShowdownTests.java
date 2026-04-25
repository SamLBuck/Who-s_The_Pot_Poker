package com.whosthepot.game;

import static com.whosthepot.game.BettingAction.CALL;
import static com.whosthepot.game.BettingAction.CHECK;
import static com.whosthepot.game.Card.Rank.ACE;
import static com.whosthepot.game.Card.Rank.EIGHT;
import static com.whosthepot.game.Card.Rank.FOUR;
import static com.whosthepot.game.Card.Rank.KING;
import static com.whosthepot.game.Card.Rank.NINE;
import static com.whosthepot.game.Card.Rank.THREE;
import static com.whosthepot.game.Card.Rank.TWO;
import static com.whosthepot.game.Card.Suit.CLUBS;
import static com.whosthepot.game.Card.Suit.DIAMONDS;
import static com.whosthepot.game.Card.Suit.HEARTS;
import static com.whosthepot.game.Card.Suit.SPADES;
import static org.assertj.core.api.Assertions.assertThat;

import com.whosthepot.room.PlayerSeat;
import java.util.List;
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
