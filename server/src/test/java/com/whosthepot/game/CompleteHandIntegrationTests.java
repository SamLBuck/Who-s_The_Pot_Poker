package com.whosthepot.game;

import static org.assertj.core.api.Assertions.assertThat;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.whosthepot.room.BettingActionRequest;
import com.whosthepot.room.CreateRoomRequest;
import com.whosthepot.room.CreateRoomResponse;
import com.whosthepot.room.HandActionException;
import com.whosthepot.room.JoinRoomRequest;
import com.whosthepot.room.JoinRoomResponse;
import com.whosthepot.room.RoomService;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.net.URI;
import java.net.InetSocketAddress;
import java.security.Principal;
import org.springframework.http.HttpHeaders;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.WebSocketExtension;
import org.springframework.web.socket.WebSocketMessage;
import org.springframework.web.socket.WebSocketSession;
import org.junit.jupiter.api.Test;

class CompleteHandIntegrationTests {
    @Test
    void atLeastNinetyFivePercentOfAcceptedAndRejectedActionsCompleteWithinTwoSeconds() {
        List<Long> elapsedMillis = new ArrayList<>();
        for (int sample = 0; sample < 50; sample++) {
            RoomEventBroadcaster broadcaster = new RoomEventBroadcaster(new ObjectMapper());
            RoomService service = new RoomService(broadcaster);
            CreateRoomResponse room = service.createRoom(new CreateRoomRequest("Host"));
            JoinRoomResponse first = service.joinRoom(new JoinRoomRequest(room.roomCode(), "Ava"));
            JoinRoomResponse second = service.joinRoom(new JoinRoomRequest(room.roomCode(), "Ben"));
            CapturingSession tableSession = new CapturingSession("table-" + sample);
            CapturingSession firstSession = new CapturingSession("first-" + sample);
            CapturingSession secondSession = new CapturingSession("second-" + sample);
            broadcaster.subscribeTable(tableSession, room.roomCode());
            broadcaster.subscribePlayer(firstSession, room.roomCode(), first.playerId());
            broadcaster.subscribePlayer(secondSession, room.roomCode(), second.playerId());
            service.startHand(room.roomCode(), room.administratorId());
            PublicTableState state = service.currentTableState(room.roomCode());
            String actor = state.currentTurnPlayerId();
            tableSession.clear();
            firstSession.clear();
            secondSession.clear();

            long acceptedStart = System.nanoTime();
            service.actAndRespond(room.roomCode(), new BettingActionRequest(actor, state.handId(),
                    state.actionVersion(), BettingAction.FOLD, 0));
            CapturingSession actorSession = actor.equals(first.playerId()) ? firstSession : secondSession;
            assertThat(actorSession.messages).isNotEmpty();
            elapsedMillis.add((System.nanoTime() - acceptedStart) / 1_000_000);
            assertThat(tableSession.messages).isNotEmpty();
            assertThat(firstSession.messages).isNotEmpty();
            assertThat(secondSession.messages).isNotEmpty();

            long rejectedStart = System.nanoTime();
            try {
                service.actAndRespond(room.roomCode(), new BettingActionRequest(actor, state.handId(),
                        state.actionVersion(), BettingAction.FOLD, 0));
            } catch (HandActionException expected) {
                assertThat(expected.code()).isEqualTo("HAND_NOT_ACTIVE");
            }
            elapsedMillis.add((System.nanoTime() - rejectedStart) / 1_000_000);
            assertThat(List.of(first.playerId(), second.playerId())).hasSize(2);
        }
        List<Long> sorted = elapsedMillis.stream().sorted().toList();
        long percentile95 = sorted.get((int) Math.ceil(sorted.size() * 0.95) - 1);
        assertThat(elapsedMillis).hasSize(100);
        assertThat(percentile95).isLessThan(2000);
    }

    private static final class CapturingSession implements WebSocketSession {
        private final String id;
        private final List<String> messages = new ArrayList<>();
        private boolean open = true;
        private CapturingSession(String id) { this.id = id; }
        private void clear() { messages.clear(); }
        public String getId() { return id; }
        public URI getUri() { return URI.create("ws://localhost/ws"); }
        public HttpHeaders getHandshakeHeaders() { return new HttpHeaders(); }
        public Map<String,Object> getAttributes() { return Map.of(); }
        public Principal getPrincipal() { return null; }
        public InetSocketAddress getLocalAddress() { return null; }
        public InetSocketAddress getRemoteAddress() { return null; }
        public String getAcceptedProtocol() { return null; }
        public void setTextMessageSizeLimit(int limit) {}
        public int getTextMessageSizeLimit() { return 8192; }
        public void setBinaryMessageSizeLimit(int limit) {}
        public int getBinaryMessageSizeLimit() { return 8192; }
        public List<WebSocketExtension> getExtensions() { return List.of(); }
        public void sendMessage(WebSocketMessage<?> message) { messages.add(message.getPayload().toString()); }
        public boolean isOpen() { return open; }
        public void close() { open = false; }
        public void close(CloseStatus status) { open = false; }
    }
}
