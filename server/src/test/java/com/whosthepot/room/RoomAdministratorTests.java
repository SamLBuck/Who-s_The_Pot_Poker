package com.whosthepot.room;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;

import com.whosthepot.game.RoomEventBroadcaster;
import org.junit.jupiter.api.Test;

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
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("administrator");

        roomService.startHand(created.roomCode(), created.administratorId());

        assertThat(roomService.currentTableState(created.roomCode())).isNotNull();
        assertThat(roomService.currentTableState(created.roomCode()).players()).hasSize(2);
    }
}
