package com.whosthepot.game;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.whosthepot.room.PlayerSeat;
import java.security.SecureRandom;
import java.util.List;
import org.junit.jupiter.api.Test;

class HandStateActionOpportunityTests {
    @Test
    void versionsActionsAndRejectsReplaysWithoutMutation() {
        HandState hand = hand();
        String handId = hand.handId();
        long version = hand.actionVersion();
        int pot = hand.pot();

        hand.act("p1", handId, version, BettingAction.CALL, 0);

        assertThat(hand.actionVersion()).isEqualTo(version + 1);
        int updatedPot = hand.pot();
        assertThat(updatedPot).isGreaterThan(pot);
        assertThatThrownBy(() -> hand.act("p1", handId, version, BettingAction.CALL, 0))
                .hasMessageContaining("stale");
        assertThat(hand.pot()).isEqualTo(updatedPot);
        assertThat(hand.actionVersion()).isEqualTo(version + 1);
    }

    @Test
    void describesOnlyServerLegalActionsAndFullRaiseBounds() {
        HandState hand = hand();
        PrivatePlayerState state = hand.privatePlayerStates("ROOM").stream()
                .filter(player -> player.playerId().equals("p1"))
                .findFirst().orElseThrow();

        assertThat(state.actionOpportunity().legalActions())
                .containsExactly(BettingAction.FOLD, BettingAction.CALL, BettingAction.RAISE);
        assertThat(state.actionOpportunity().minimumTarget()).isEqualTo(20);
        assertThat(state.actionOpportunity().maximumTarget()).isEqualTo(999);
    }

    @Test
    void rejectsStackExhaustingCallAsUnsupportedAllIn() {
        HandState hand = HandState.start(List.of(
                new PlayerSeat("p1", "Ava", 10),
                new PlayerSeat("p2", "Ben", 1000)
        ), new SecureRandom(), 0);

        assertThat(hand.privatePlayerStates("ROOM").getFirst().actionOpportunity().legalActions())
                .doesNotContain(BettingAction.CALL);
        assertThatThrownBy(() -> hand.act("p1", BettingAction.CALL, 0))
                .hasMessageContaining("All-in and side pots");
    }

    private HandState hand() {
        return HandState.start(List.of(
                new PlayerSeat("p1", "Ava", 1000),
                new PlayerSeat("p2", "Ben", 1000),
                new PlayerSeat("p3", "Cam", 1000)
        ), new SecureRandom(), 0);
    }
}
