package com.whosthepot.game;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.whosthepot.room.PlayerSeat;
import java.security.SecureRandom;
import java.util.List;
import org.junit.jupiter.api.Test;

class HandStateBettingTests {
    @Test
    void postsBlindsAndStartsPreflopActionLeftOfBigBlind() {
        HandState hand = startThreePlayerHand();

        assertThat(hand.dealerButtonPlayerId()).isEqualTo("p1");
        assertThat(hand.player("p2").streetBet()).isEqualTo(HandState.DEFAULT_SMALL_BLIND);
        assertThat(hand.player("p3").streetBet()).isEqualTo(HandState.DEFAULT_BIG_BLIND);
        assertThat(hand.currentBet()).isEqualTo(HandState.DEFAULT_BIG_BLIND);
        assertThat(hand.pot()).isEqualTo(HandState.DEFAULT_SMALL_BLIND + HandState.DEFAULT_BIG_BLIND);
        assertThat(hand.currentTurnPlayerId()).isEqualTo("p1");
    }

    @Test
    void headsUpDealerPostsSmallBlindAndActsFirstPreflop() {
        HandState hand = HandState.start(
                List.of(
                        new PlayerSeat("p1", "Ava", 1000),
                        new PlayerSeat("p2", "Ben", 1000)
                ),
                new SecureRandom(),
                0
        );

        assertThat(hand.player("p1").streetBet()).isEqualTo(HandState.DEFAULT_SMALL_BLIND);
        assertThat(hand.player("p2").streetBet()).isEqualTo(HandState.DEFAULT_BIG_BLIND);
        assertThat(hand.currentTurnPlayerId()).isEqualTo("p1");
    }

    @Test
    void validatesLegalActionsForTurnAndBetPressure() {
        HandState hand = startThreePlayerHand();

        assertThatThrownBy(() -> hand.act("p2", BettingAction.CALL, 0))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("not this player's turn");

        assertThatThrownBy(() -> hand.act("p1", BettingAction.CHECK, 0))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("Cannot check");

        hand.act("p1", BettingAction.CALL, 0);
        assertThat(hand.currentTurnPlayerId()).isEqualTo("p2");

        assertThatThrownBy(() -> hand.act("p2", BettingAction.BET, 20))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("Use raise");
    }

    @Test
    void callUpdatesPotAndAdvancesRoundWhenEveryoneMatches() {
        HandState hand = startThreePlayerHand();

        hand.act("p1", BettingAction.CALL, 0);
        hand.act("p2", BettingAction.CALL, 0);
        hand.act("p3", BettingAction.CHECK, 0);

        assertThat(hand.street()).isEqualTo(BettingStreet.FLOP);
        assertThat(hand.pot()).isEqualTo(30);
        assertThat(hand.currentBet()).isZero();
        assertThat(hand.player("p1").streetBet()).isZero();
        assertThat(hand.player("p2").streetBet()).isZero();
        assertThat(hand.currentTurnPlayerId()).isEqualTo("p2");
    }

    @Test
    void raiseReopensActionAndAddsOnlyNeededChipsToPot() {
        HandState hand = startThreePlayerHand();

        hand.act("p1", BettingAction.RAISE, 30);
        assertThat(hand.currentBet()).isEqualTo(30);
        assertThat(hand.pot()).isEqualTo(45);
        assertThat(hand.currentTurnPlayerId()).isEqualTo("p2");

        hand.act("p2", BettingAction.CALL, 0);
        assertThat(hand.pot()).isEqualTo(70);

        hand.act("p3", BettingAction.CALL, 0);
        assertThat(hand.pot()).isEqualTo(90);

        assertThat(hand.street()).isEqualTo(BettingStreet.FLOP);
        assertThat(hand.currentTurnPlayerId()).isEqualTo("p2");
    }

    @Test
    void foldEndsHandWhenOnlyOnePlayerRemains() {
        HandState hand = startThreePlayerHand();

        hand.act("p1", BettingAction.FOLD, 0);
        hand.act("p2", BettingAction.FOLD, 0);

        assertThat(hand.handComplete()).isTrue();
        assertThat(hand.publicTableState("ROOM").winnerPlayerId()).isEqualTo("p3");
        assertThat(hand.player("p3").stack()).isEqualTo(1005);
        assertThat(hand.pot()).isZero();
    }

    @Test
    void rejectsActionsThatWouldRequireUnsupportedAllIn() {
        HandState hand = HandState.start(
                List.of(
                        new PlayerSeat("p1", "Ava", 20),
                        new PlayerSeat("p2", "Ben", 1000)
                ),
                new SecureRandom(),
                0
        );

        assertThatThrownBy(() -> hand.act("p1", BettingAction.RAISE, 100))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("All-in and side pots");
    }

    @Test
    void automaticallyProgressesEveryStreetAndConservesChipsAtShowdown() {
        HandState hand = HandState.start(List.of(
                new PlayerSeat("p1", "Ava", 1000), new PlayerSeat("p2", "Ben", 1000)),
                new SecureRandom(), 0);
        int initialTotal = hand.player("p1").stack() + hand.player("p2").stack() + hand.pot();
        hand.act("p1", BettingAction.CALL, 0);
        hand.act("p2", BettingAction.CHECK, 0);
        assertThat(hand.street()).isEqualTo(BettingStreet.FLOP);
        for (BettingStreet expected : List.of(BettingStreet.TURN, BettingStreet.RIVER)) {
            hand.act("p2", BettingAction.CHECK, 0);
            hand.act("p1", BettingAction.CHECK, 0);
            assertThat(hand.street()).isEqualTo(expected);
        }
        hand.act("p2", BettingAction.CHECK, 0);
        hand.act("p1", BettingAction.CHECK, 0);
        assertThat(hand.handComplete()).isTrue();
        assertThat(hand.pot()).isZero();
        assertThat(hand.player("p1").stack() + hand.player("p2").stack()).isEqualTo(initialTotal);
        assertThatThrownBy(() -> hand.act("p1", BettingAction.CHECK, 0))
                .isInstanceOf(IllegalStateException.class).hasMessageContaining("complete");
    }

    private HandState startThreePlayerHand() {
        return HandState.start(
                List.of(
                        new PlayerSeat("p1", "Ava", 1000),
                        new PlayerSeat("p2", "Ben", 1000),
                        new PlayerSeat("p3", "Cam", 1000)
                ),
                new SecureRandom(),
                0
        );
    }
}
