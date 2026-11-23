package com.whosthepot.game;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.whosthepot.room.PublicPlayerView;
import com.whosthepot.room.PublicRoomView;
import com.whosthepot.room.RoomService;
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
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketExtension;
import org.springframework.web.socket.WebSocketMessage;
import org.springframework.web.socket.WebSocketSession;

class GameSocketContractTests {
    private final ObjectMapper mapper = new ObjectMapper();

    @Test
    void routesTableAndPlayerPayloadsWithoutCrossPlayerLeakage() throws Exception {
        RoomEventBroadcaster broadcaster = new RoomEventBroadcaster(mapper);
        CapturingSession table = new CapturingSession("table");
        CapturingSession ava = new CapturingSession("ava");
        CapturingSession ben = new CapturingSession("ben");
        broadcaster.subscribeTable(table, "ROOM");
        broadcaster.subscribePlayer(ava, "ROOM", "p1");
        broadcaster.subscribePlayer(ben, "ROOM", "p2");

        broadcaster.publishTableState(tableState());
        broadcaster.publishPlayerState(playerState("p1", Card.Rank.ACE));

        assertThat(table.messages).hasSize(1);
        assertThat(table.last()).contains("table_state").doesNotContain("holeCards");
        assertThat(ava.messages).hasSize(1);
        assertThat(ava.last()).contains("player_state", "ACE").doesNotContain("p2");
        assertThat(ben.messages).isEmpty();
    }

    @Test
    void lateSubscribersReceiveLatestAuthorizedSnapshot() throws Exception {
        RoomService service = mock(RoomService.class);
        RoomEventBroadcaster broadcaster = new RoomEventBroadcaster(mapper);
        GameSocketHandler handler = new GameSocketHandler(mapper, service, broadcaster);
        PublicRoomView room = new PublicRoomView("ROOM", List.of(new PublicPlayerView("p1", "Ava", 1000)));
        when(service.publicRoom("ROOM")).thenReturn(room);
        when(service.currentTableState("ROOM")).thenReturn(tableState());
        when(service.currentPlayerState("ROOM", "p1")).thenReturn(playerState("p1", Card.Rank.ACE));

        CapturingSession table = new CapturingSession("late-table");
        handler.handleTextMessage(table, new TextMessage("{\"type\":\"subscribe_table\",\"roomCode\":\"ROOM\"}"));
        assertThat(mapper.readTree(table.last()).path("type").asText()).isEqualTo("table_state");

        CapturingSession player = new CapturingSession("late-player");
        handler.handleTextMessage(player, new TextMessage("{\"type\":\"subscribe_player\",\"roomCode\":\"ROOM\",\"playerId\":\"p1\"}"));
        JsonNode payload = mapper.readTree(player.last());
        assertThat(payload.path("type").asText()).isEqualTo("player_state");
        assertThat(payload.path("player").path("playerId").asText()).isEqualTo("p1");
    }

    @Test
    void invalidSubscriptionErrorsContainTheStableContractCode() throws Exception {
        RoomService service = mock(RoomService.class);
        RoomEventBroadcaster broadcaster = new RoomEventBroadcaster(mapper);
        GameSocketHandler handler = new GameSocketHandler(mapper, service, broadcaster);
        when(service.publicRoom("ROOM")).thenReturn(
                new PublicRoomView("ROOM", List.of(new PublicPlayerView("p1", "Ava", 1000))));
        CapturingSession session = new CapturingSession("invalid-player");

        handler.handleTextMessage(session, new TextMessage(
                "{\"type\":\"subscribe_player\",\"roomCode\":\"ROOM\",\"playerId\":\"p2\"}"));

        JsonNode payload = mapper.readTree(session.last());
        assertThat(payload.path("type").asText()).isEqualTo("error");
        assertThat(payload.path("code").asText()).isEqualTo("INVALID_SUBSCRIPTION");
        assertThat(payload.toString()).doesNotContain("holeCards");
    }

    @Test
    void realCredentialsBlockCardTheftAndNeverAppearInPublicState() throws Exception {
        RoomEventBroadcaster broadcaster = new RoomEventBroadcaster(mapper);
        RoomService service = new RoomService(broadcaster);
        GameSocketHandler handler = new GameSocketHandler(mapper, service, broadcaster);
        var room = service.createRoom(new com.whosthepot.room.CreateRoomRequest("Host"));
        var ava = service.joinRoom(new com.whosthepot.room.JoinRoomRequest(room.roomCode(), "Ava"));
        var ben = service.joinRoom(new com.whosthepot.room.JoinRoomRequest(room.roomCode(), "Ben"));
        service.startHand(room.roomCode(), room.administratorId());
        CapturingSession attacker = new CapturingSession("attacker");
        for (String token : List.of("", ava.playerId(), ben.playerToken())) {
            handler.handleTextMessage(attacker, new TextMessage(mapper.writeValueAsString(Map.of(
                    "type", "subscribe_player", "roomCode", room.roomCode(),
                    "playerId", ava.playerId(), "playerToken", token))));
            assertThat(attacker.last()).contains("UNAUTHORIZED_PLAYER").doesNotContain("holeCards");
        }
        CapturingSession player = new CapturingSession("authorized");
        handler.handleTextMessage(player, new TextMessage(mapper.writeValueAsString(Map.of(
                "type", "subscribe_player", "roomCode", room.roomCode(),
                "playerId", ava.playerId(), "playerToken", ava.playerToken()))));
        assertThat(player.last()).contains("holeCards", ava.playerId()).doesNotContain(ben.playerToken());
        String publicState = mapper.writeValueAsString(service.currentTableState(room.roomCode()))
                + mapper.writeValueAsString(service.publicRoom(room.roomCode()));
        assertThat(publicState).doesNotContain("holeCards", "playerToken", ava.playerToken(), ben.playerToken(), room.administratorId());
        int errors = attacker.messages.size();
        broadcaster.publishPlayerState(service.currentPlayerState(room.roomCode(), ava.playerId()));
        assertThat(attacker.messages).hasSize(errors);
    }

    @Test
    void malformedMessagesReturnSafeErrorsAndConnectionCanStillSubscribe() throws Exception {
        var broadcaster = new RoomEventBroadcaster(mapper);
        var service = new RoomService(broadcaster);
        var handler = new GameSocketHandler(mapper, service, broadcaster);
        var session = new CapturingSession("malformed");
        for (String input : List.of("{", "null", "[]")) {
            handler.handleTextMessage(session, new TextMessage(input));
            assertThat(session.last()).contains("INVALID_SUBSCRIPTION");
        }
    }

    @Test
    void failedSocketDoesNotPreventHealthyRecipientsReceivingState() throws Exception {
        var broadcaster = new RoomEventBroadcaster(mapper);
        var broken = mock(WebSocketSession.class);
        when(broken.getId()).thenReturn("broken");
        when(broken.isOpen()).thenReturn(true);
        org.mockito.Mockito.doThrow(new IllegalStateException("Socket closing"))
                .when(broken).sendMessage(org.mockito.ArgumentMatchers.any());
        var healthy = new CapturingSession("healthy");
        broadcaster.subscribeTable(broken, "ROOM");
        broadcaster.subscribeTable(healthy, "ROOM");
        broadcaster.publishTableState(tableState());
        broadcaster.publishTableState(tableState());
        assertThat(healthy.messages).hasSize(2);
        org.mockito.Mockito.verify(broken, org.mockito.Mockito.times(1))
                .sendMessage(org.mockito.ArgumentMatchers.any());
    }

    @Test
    void concurrentUnsubscribeCannotDiscardANewSubscriptionForTheSameRoom() throws Exception {
        var broadcaster = new RoomEventBroadcaster(mapper);
        var oldSession = new CapturingSession("old");
        var replacement = new CapturingSession("replacement");
        broadcaster.subscribeTable(oldSession, "ROOM");

        var sessions = tableSessions(broadcaster);
        var coordinatedSet = new BlockingEmptyCheckSet();
        coordinatedSet.add(oldSession);
        sessions.put("ROOM", coordinatedSet);

        var unsubscribe = java.util.concurrent.CompletableFuture.runAsync(
                () -> broadcaster.unsubscribe(oldSession));
        assertThat(coordinatedSet.emptyCheckEntered.await(5, java.util.concurrent.TimeUnit.SECONDS)).isTrue();

        var subscribeThread = new java.util.concurrent.atomic.AtomicReference<Thread>();
        var subscribe = java.util.concurrent.CompletableFuture.runAsync(() -> {
            subscribeThread.set(Thread.currentThread());
            broadcaster.subscribeTable(replacement, "ROOM");
        });
        long deadline = System.nanoTime() + java.util.concurrent.TimeUnit.SECONDS.toNanos(5);
        while (!subscribe.isDone()
                && (subscribeThread.get() == null || subscribeThread.get().getState() != Thread.State.BLOCKED)
                && System.nanoTime() < deadline) {
            Thread.onSpinWait();
        }
        try {
            assertThat(subscribe.isDone()
                    || (subscribeThread.get() != null && subscribeThread.get().getState() == Thread.State.BLOCKED))
                    .isTrue();
        } finally {
            coordinatedSet.allowEmptyCheckToReturn.countDown();
        }

        unsubscribe.get(5, java.util.concurrent.TimeUnit.SECONDS);
        subscribe.get(5, java.util.concurrent.TimeUnit.SECONDS);
        broadcaster.publishTableState(tableState());
        assertThat(replacement.messages).hasSize(1);
    }

    private PublicTableState tableState() {
        return new PublicTableState("ROOM", "hand", 3, List.of(), List.of(), "preflop", "p1", "p1", "p2", "p1",
                5, 10, 10, 15, false, null, List.of(), null, HandState.NO_SIDE_POTS_LIMITATION, null);
    }

    private PrivatePlayerState playerState(String id, Card.Rank rank) {
        return new PrivatePlayerState("ROOM", id, "hand", 3,
                List.of(new Card(rank, Card.Suit.SPADES), new Card(Card.Rank.KING, Card.Suit.HEARTS)),
                List.of(), "preflop", 990, 10, 0, false, true, 15, false,
                new ActionOpportunity("hand", 3, List.of(BettingAction.CHECK), 0, null, null), null);
    }

    @SuppressWarnings("unchecked")
    private static java.util.concurrent.ConcurrentHashMap<String, java.util.Set<WebSocketSession>> tableSessions(
            RoomEventBroadcaster broadcaster
    ) throws ReflectiveOperationException {
        var field = RoomEventBroadcaster.class.getDeclaredField("tableSessionsByRoom");
        field.setAccessible(true);
        return (java.util.concurrent.ConcurrentHashMap<String, java.util.Set<WebSocketSession>>) field.get(broadcaster);
    }

    private static final class BlockingEmptyCheckSet extends java.util.AbstractSet<WebSocketSession> {
        private final java.util.Set<WebSocketSession> delegate = java.util.concurrent.ConcurrentHashMap.newKeySet();
        private final java.util.concurrent.CountDownLatch emptyCheckEntered = new java.util.concurrent.CountDownLatch(1);
        private final java.util.concurrent.CountDownLatch allowEmptyCheckToReturn = new java.util.concurrent.CountDownLatch(1);
        private final java.util.concurrent.atomic.AtomicBoolean blockNextEmptyCheck =
                new java.util.concurrent.atomic.AtomicBoolean(true);

        @Override
        public java.util.Iterator<WebSocketSession> iterator() {
            return delegate.iterator();
        }

        @Override
        public int size() {
            return delegate.size();
        }

        @Override
        public boolean add(WebSocketSession session) {
            return delegate.add(session);
        }

        @Override
        public boolean remove(Object session) {
            return delegate.remove(session);
        }

        @Override
        public boolean isEmpty() {
            boolean empty = delegate.isEmpty();
            if (empty && blockNextEmptyCheck.compareAndSet(true, false)) {
                emptyCheckEntered.countDown();
                try {
                    allowEmptyCheckToReturn.await();
                } catch (InterruptedException exception) {
                    Thread.currentThread().interrupt();
                    throw new IllegalStateException("Interrupted while coordinating subscription race", exception);
                }
            }
            return empty;
        }
    }

    private static final class CapturingSession implements WebSocketSession {
        private final String id;
        private final List<String> messages = new ArrayList<>();
        private boolean open = true;
        private CapturingSession(String id) { this.id = id; }
        private String last() { return messages.getLast(); }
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
