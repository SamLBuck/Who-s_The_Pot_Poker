package com.whosthepot.room;

import static com.whosthepot.game.BettingAction.FOLD;
import static org.assertj.core.api.Assertions.assertThat;

import com.whosthepot.game.PrivatePlayerState;
import com.whosthepot.game.PublicTableState;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

class RoomDealerButtonTests {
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
