package com.whosthepot.room;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.whosthepot.game.PublicTableState;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest
@AutoConfigureMockMvc
class RoomControllerHandContractTests {
    @Autowired MockMvc mockMvc;
    @Autowired ObjectMapper objectMapper;
    @Autowired RoomService roomService;

    @Test
    void hostCanStartAndCompleteAHandThroughTheRestContract() throws Exception {
        Fixture fixture = createRoomWithTwoPlayers();

        String startPayload = "{\"administratorId\":\"" + fixture.administratorId + "\"}";
        String response = mockMvc.perform(post("/api/rooms/{roomCode}/hand/start", fixture.roomCode)
                        .contentType(MediaType.APPLICATION_JSON).content(startPayload))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.roomCode").value(fixture.roomCode))
                .andExpect(jsonPath("$.handId").isNotEmpty())
                .andExpect(jsonPath("$.acceptedActionVersion").value(0))
                .andReturn().getResponse().getContentAsString();

        JsonNode accepted = objectMapper.readTree(response);
        PublicTableState table = roomService.currentTableState(fixture.roomCode);
        String actor = table.currentTurnPlayerId();
        act(fixture.roomCode, actor, accepted.path("handId").asText(), table.actionVersion(), "FOLD", 0)
                .andExpect(status().isOk());

        assertThat(roomService.currentTableState(fixture.roomCode).handComplete()).isTrue();
        assertThat(roomService.currentTableState(fixture.roomCode).result().completionReason()).isEqualTo("FOLD_WIN");
    }

    @Test
    void rejectsNonHostStartWithoutChangingState() throws Exception {
        Fixture fixture = createRoomWithTwoPlayers();
        mockMvc.perform(post("/api/rooms/{roomCode}/hand/start", fixture.roomCode)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"administratorId\":\"intruder\"}"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("NOT_HOST"))
                .andExpect(jsonPath("$.message").value(org.hamcrest.Matchers.containsString("administrator")));
        assertThat(roomService.currentTableState(fixture.roomCode)).isNull();
    }

    @Test
    void inactiveAndInvalidAmountFailuresUseStableCodesWithoutMutation() throws Exception {
        Fixture fixture = createRoomWithTwoPlayers();
        act(fixture.roomCode, "missing", "none", 0, "FOLD", 0)
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("HAND_NOT_ACTIVE"));

        roomService.startHand(fixture.roomCode, fixture.administratorId);
        PublicTableState before = roomService.currentTableState(fixture.roomCode);
        act(fixture.roomCode, before.currentTurnPlayerId(), before.handId(), before.actionVersion(), "RAISE", 9999)
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("INVALID_AMOUNT"));
        assertThat(roomService.currentTableState(fixture.roomCode)).isEqualTo(before);
    }

    @Test
    void missingRoomUsesTheContractCode() throws Exception {
        mockMvc.perform(post("/api/rooms/NOPE/hand/start")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"administratorId\":\"admin\"}"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.code").value("ROOM_NOT_FOUND"));
    }

    @Test
    void staleDuplicatePriorHandAndOutOfTurnCommandsReturnStructuredImmutableRejections() throws Exception {
        Fixture fixture = createRoomWithTwoPlayers();
        roomService.startHand(fixture.roomCode, fixture.administratorId);
        PublicTableState before = roomService.currentTableState(fixture.roomCode);
        String wrongPlayer = before.players().stream()
                .map(player -> player.id())
                .filter(id -> !id.equals(before.currentTurnPlayerId()))
                .findFirst().orElseThrow();

        act(fixture.roomCode, wrongPlayer, before.handId(), before.actionVersion(), "FOLD", 0)
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("OUT_OF_TURN"))
                .andExpect(jsonPath("$.currentHandId").value(before.handId()))
                .andExpect(jsonPath("$.currentActionVersion").value(before.actionVersion()));
        assertThat(roomService.currentTableState(fixture.roomCode)).isEqualTo(before);

        act(fixture.roomCode, before.currentTurnPlayerId(), "prior-hand", before.actionVersion(), "FOLD", 0)
                .andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("STALE_ACTION"));
        assertThat(roomService.currentTableState(fixture.roomCode)).isEqualTo(before);

        act(fixture.roomCode, before.currentTurnPlayerId(), before.handId(), before.actionVersion() + 1, "FOLD", 0)
                .andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("STALE_ACTION"));
        assertThat(roomService.currentTableState(fixture.roomCode)).isEqualTo(before);
    }

    private org.springframework.test.web.servlet.ResultActions act(
            String roomCode, String playerId, String handId, long version, String action, int amount
    ) throws Exception {
        String payload = objectMapper.writeValueAsString(new java.util.LinkedHashMap<>(java.util.Map.of(
                "playerId", playerId, "handId", handId, "actionVersion", version,
                "action", action, "amount", amount)));
        return mockMvc.perform(post("/api/rooms/{roomCode}/hand/action", roomCode)
                .contentType(MediaType.APPLICATION_JSON).content(payload));
    }

    private Fixture createRoomWithTwoPlayers() {
        CreateRoomResponse room = roomService.createRoom(new CreateRoomRequest("Host"));
        roomService.joinRoom(new JoinRoomRequest(room.roomCode(), "Ava"));
        roomService.joinRoom(new JoinRoomRequest(room.roomCode(), "Ben"));
        return new Fixture(room.roomCode(), room.administratorId());
    }

    private record Fixture(String roomCode, String administratorId) {}
}
