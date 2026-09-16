package com.whosthepot.room;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;

import com.whosthepot.game.RoomEventBroadcaster;
import org.junit.jupiter.api.Test;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;

class RoomAdministratorTests {
    @Test
    void tableAdministratorIsNotAutomaticallySeatedAndControlsHandStart() {
        RoomService roomService = new RoomService(mock(RoomEventBroadcaster.class));
        CreateRoomResponse created = roomService.createRoom(new CreateRoomRequest("Table host"));

        assertThat(created.administratorId()).isNotBlank();
        assertThat(created.room().players()).isEmpty();

        roomService.joinRoom(new JoinRoomRequest(created.roomCode(), "Ava"));
        roomService.joinRoom(new JoinRoomRequest(created.roomCode(), "Ben"));

        assertThatThrownBy(() -> roomService.startHand(created.roomCode(), "not-the-admin"))
                .isInstanceOf(HandActionException.class)
                .hasMessageContaining("administrator");

        roomService.startHand(created.roomCode(), created.administratorId());

        assertThat(roomService.currentTableState(created.roomCode())).isNotNull();
        assertThat(roomService.currentTableState(created.roomCode()).players()).hasSize(2);
    }

    @Test
    void concurrentSameVersionActionsAcceptOnceAndLeaveRejectedStateImmutable() throws Exception {
        Room room = new Room("ROOM", "admin");
        room.addPlayer(new PlayerSeat("p1", "Ava", 1000));
        room.addPlayer(new PlayerSeat("p2", "Ben", 1000));
        room.startHand(new java.security.SecureRandom());
        var before = room.currentTableState();
        BettingActionRequest request = new BettingActionRequest(before.currentTurnPlayerId(), before.handId(),
                before.actionVersion(), com.whosthepot.game.BettingAction.CALL, 0);
        CountDownLatch ready = new CountDownLatch(2);
        CountDownLatch go = new CountDownLatch(1);
        var outcomes = java.util.Collections.synchronizedList(new java.util.ArrayList<String>());
        try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
            for (int index = 0; index < 2; index++) {
                executor.submit(() -> {
                    ready.countDown();
                    go.await();
                    try { room.act(request); outcomes.add("accepted"); }
                    catch (HandActionException exception) { outcomes.add(exception.code()); }
                    return null;
                });
            }
            ready.await();
            go.countDown();
        }
        assertThat(outcomes).containsExactlyInAnyOrder("accepted", "STALE_ACTION");
        assertThat(room.currentTableState().actionVersion()).isEqualTo(before.actionVersion() + 1);
        assertThat(room.currentTableState().pot()).isEqualTo(20);
    }
}
