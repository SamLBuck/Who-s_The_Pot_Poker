package com.whosthepot.room;

import static com.whosthepot.game.BettingAction.FOLD;
import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.whosthepot.game.PrivatePlayerState;
import com.whosthepot.game.PublicTableState;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

class RoomDealerButtonTests {
    @Test
    void requiresTwoBlindEligiblePlayersAndRejectsAnActiveHand() {
        Room room = new Room("ROOM", "admin");
        room.addPlayer(new PlayerSeat("short", "Short", 5));
        room.addPlayer(new PlayerSeat("funded", "Funded", 1000));
        assertThatThrownBy(() -> room.startHand(new SecureRandom()))
                .isInstanceOf(HandActionException.class).hasMessageContaining("two blind-eligible players");

        room.addPlayer(new PlayerSeat("second", "Second", 1000));
        room.startHand(new SecureRandom());
        assertThat(latestTableState(room).players()).extracting(player -> player.id())
                .containsExactly("short", "funded", "second");
        assertThatThrownBy(() -> room.startHand(new SecureRandom()))
                .isInstanceOf(HandActionException.class).hasMessageContaining("already in progress");
    }

    @Test
    void eligibilityUsesAvailabilityAndTheAssignedBlindBoundary() {
        Room room = new Room("ROOM", "admin");
        room.addPlayer(new PlayerSeat("dealer", "Dealer", 6));
        room.addPlayer(new PlayerSeat("unavailable", "Away", 1000, false));
        room.addPlayer(new PlayerSeat("funded", "Funded", 1000));
        room.addPlayer(new PlayerSeat("big-boundary", "Exact big blind", 10));
        room.startHand(new SecureRandom());

        PublicTableState state = latestTableState(room);
        assertThat(state.players()).extracting(player -> player.id())
                .containsExactly("dealer", "funded")
                .doesNotContain("unavailable", "big-boundary");
        assertThat(state.dealerButtonPlayerId()).isEqualTo("dealer");
        assertThat(state.players()).filteredOn(player -> player.id().equals("dealer")).first()
                .extracting(player -> player.streetBet()).isEqualTo(5);
    }

    @Test
    void headsUpDealerPostsSmallBlindAndActsFirstPreflop() {
        Room room = new Room("ROOM", "admin");
        room.addPlayer(new PlayerSeat("p1", "Ava", 1000));
        room.addPlayer(new PlayerSeat("p2", "Ben", 1000));
        room.startHand(new SecureRandom());
        PublicTableState state = latestTableState(room);
        assertThat(state.dealerButtonPlayerId()).isEqualTo("p1");
        assertThat(state.smallBlindPlayerId()).isEqualTo("p1");
        assertThat(state.bigBlindPlayerId()).isEqualTo("p2");
        assertThat(state.currentTurnPlayerId()).isEqualTo("p1");
        assertThat(state.players()).filteredOn(player -> player.id().equals("p1")).first()
                .extracting(player -> player.streetBet()).isEqualTo(5);
    }

    @Test
    void rotatesDealerButtonForTheNextHandAfterHandCompletes() {
        Room room = new Room("ROOM", "admin");
        room.addPlayer(new PlayerSeat("p1", "Ava", 1000));
        room.addPlayer(new PlayerSeat("p2", "Ben", 1000));
        room.addPlayer(new PlayerSeat("p3", "Cam", 1000));

        room.startHand(new SecureRandom());
        PublicTableState firstHand = latestTableState(room);
        assertThat(firstHand.dealerButtonPlayerId()).isEqualTo("p1");

        room.act("p1", FOLD, 0);
        room.act("p2", FOLD, 0);
        PublicTableState completedHand = latestTableState(room);
        assertThat(completedHand.handComplete()).isTrue();

        room.startHand(new SecureRandom());
        PublicTableState secondHand = latestTableState(room);
        assertThat(secondHand.dealerButtonPlayerId()).isEqualTo("p2");
    }

    private PublicTableState latestTableState(Room room) {
        List<PublicTableState> tableStates = new ArrayList<>();
        room.publishGameState(tableStates::add, this::ignorePrivateState);
        return tableStates.getLast();
    }

    private void ignorePrivateState(PrivatePlayerState ignored) {
    }
}
