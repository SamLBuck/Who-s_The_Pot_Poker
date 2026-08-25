package com.whosthepot.game;

import static org.assertj.core.api.Assertions.assertThat;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.URI;
import java.security.Principal;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.WebSocketExtension;
import org.springframework.web.socket.WebSocketMessage;
import org.springframework.web.socket.WebSocketSession;

class RoomEventBroadcasterPrivacyTests {
    @Test
    void publicStateShapeHasNoHoleCardsProperty() throws Exception {
        var fields = java.util.Arrays.stream(PublicTableState.class.getRecordComponents())
                .map(java.lang.reflect.RecordComponent::getName)
                .toList();
        assertThat(fields).doesNotContain("holeCards");
    }
    private final ObjectMapper objectMapper = new ObjectMapper();

    @Test
    void tableClientsDoNotReceiveHoleCards() throws Exception {
        RoomEventBroadcaster broadcaster = new RoomEventBroadcaster(objectMapper);
        CapturingSession tableSession = new CapturingSession("table");
        broadcaster.subscribeTable(tableSession, "ROOM1");

        broadcaster.publishTableState(new PublicTableState(
                "ROOM1",
                List.of(
                        new PublicPlayerGameState("player-1", "Ava", 1000, 0, 0, false, true),
                        new PublicPlayerGameState("player-2", "Ben", 1000, 0, 0, false, false)
                ),
                List.of(new Card(Card.Rank.ACE, Card.Suit.SPADES)),
                "flop",
                "player-1",
                "player-1",
                5,
                10,
                0,
                15,
                false,
                null,
                List.of(),
                null,
                HandState.NO_SIDE_POTS_LIMITATION
        ));

        JsonNode message = objectMapper.readTree(tableSession.lastMessage());
        assertThat(message.path("type").asText()).isEqualTo("table_state");
        assertThat(message.path("table").has("communityCards")).isTrue();
        assertThat(message.toString()).doesNotContain("holeCards");
    }

    @Test
    void playerClientsOnlyReceiveTheirOwnPrivateCards() throws Exception {
        RoomEventBroadcaster broadcaster = new RoomEventBroadcaster(objectMapper);
        CapturingSession firstPlayerSession = new CapturingSession("player-1-session");
        CapturingSession secondPlayerSession = new CapturingSession("player-2-session");
        broadcaster.subscribePlayer(firstPlayerSession, "ROOM1", "player-1");
        broadcaster.subscribePlayer(secondPlayerSession, "ROOM1", "player-2");

        PrivatePlayerState firstPlayerState = new PrivatePlayerState(
                "ROOM1",
                "player-1",
                List.of(
                        new Card(Card.Rank.ACE, Card.Suit.HEARTS),
                        new Card(Card.Rank.KING, Card.Suit.HEARTS)
                ),
                List.of(),
                "preflop",
                990,
                10,
                0,
                false,
                true,
                15,
                false
        );
        PrivatePlayerState secondPlayerState = new PrivatePlayerState(
                "ROOM1",
                "player-2",
                List.of(
                        new Card(Card.Rank.TWO, Card.Suit.CLUBS),
                        new Card(Card.Rank.THREE, Card.Suit.CLUBS)
                ),
                List.of(),
                "preflop",
                995,
                5,
                5,
                false,
                false,
                15,
                false
        );

        broadcaster.publishPlayerState(firstPlayerState);
        broadcaster.publishPlayerState(secondPlayerState);

        JsonNode firstMessage = objectMapper.readTree(firstPlayerSession.lastMessage());
        JsonNode secondMessage = objectMapper.readTree(secondPlayerSession.lastMessage());

        assertThat(firstMessage.path("player").path("playerId").asText()).isEqualTo("player-1");
        assertThat(firstMessage.path("player").path("holeCards").size()).isEqualTo(2);
        assertThat(firstMessage.toString()).doesNotContain("player-2");

        assertThat(secondMessage.path("player").path("playerId").asText()).isEqualTo("player-2");
        assertThat(secondMessage.path("player").path("holeCards").size()).isEqualTo(2);
        assertThat(secondMessage.toString()).doesNotContain("player-1");
    }

    private static class CapturingSession implements WebSocketSession {
        private final String id;
        private final List<String> messages = new ArrayList<>();
        private boolean open = true;

        private CapturingSession(String id) {
            this.id = id;
        }

        private String lastMessage() {
            assertThat(messages).isNotEmpty();
            return messages.getLast();
        }

        @Override
        public String getId() {
            return id;
        }

        @Override
        public URI getUri() {
            return URI.create("ws://localhost/ws");
        }

        @Override
        public HttpHeaders getHandshakeHeaders() {
            return new HttpHeaders();
        }

        @Override
        public Map<String, Object> getAttributes() {
            return Map.of();
        }

        @Override
        public Principal getPrincipal() {
            return null;
        }

        @Override
        public InetSocketAddress getLocalAddress() {
            return null;
        }

        @Override
        public InetSocketAddress getRemoteAddress() {
            return null;
        }

        @Override
        public String getAcceptedProtocol() {
            return null;
        }

        @Override
        public void setTextMessageSizeLimit(int messageSizeLimit) {
        }

        @Override
        public int getTextMessageSizeLimit() {
            return 8192;
        }

        @Override
        public void setBinaryMessageSizeLimit(int messageSizeLimit) {
        }

        @Override
        public int getBinaryMessageSizeLimit() {
            return 8192;
        }

        @Override
        public List<WebSocketExtension> getExtensions() {
            return List.of();
        }

        @Override
        public void sendMessage(WebSocketMessage<?> message) throws IOException {
            messages.add(message.getPayload().toString());
        }

        @Override
        public boolean isOpen() {
            return open;
        }

        @Override
        public void close() throws IOException {
            open = false;
        }

        @Override
        public void close(CloseStatus status) throws IOException {
            open = false;
        }
    }
}
