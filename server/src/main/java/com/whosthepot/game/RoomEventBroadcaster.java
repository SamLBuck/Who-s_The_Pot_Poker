package com.whosthepot.game;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.whosthepot.room.PublicRoomView;
import java.io.IOException;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;

@Component
public class RoomEventBroadcaster {
    private final ObjectMapper objectMapper;
    private final ConcurrentHashMap<String, Set<WebSocketSession>> sessionsByRoom = new ConcurrentHashMap<>();
    private final ConcurrentHashMap<String, Set<WebSocketSession>> tableSessionsByRoom = new ConcurrentHashMap<>();
    private final ConcurrentHashMap<String, Set<WebSocketSession>> playerSessionsByRoomAndPlayer = new ConcurrentHashMap<>();
    private final ConcurrentHashMap<String, String> roomBySessionId = new ConcurrentHashMap<>();
    private final ConcurrentHashMap<String, String> tableRoomBySessionId = new ConcurrentHashMap<>();
    private final ConcurrentHashMap<String, String> playerKeyBySessionId = new ConcurrentHashMap<>();

    public RoomEventBroadcaster(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    public void subscribe(WebSocketSession session, String roomCode) {
        unsubscribe(session);
        String normalizedRoomCode = roomCode.toUpperCase();
        roomBySessionId.put(session.getId(), normalizedRoomCode);
        addSession(sessionsByRoom, normalizedRoomCode, session);
    }

    public void subscribeTable(WebSocketSession session, String roomCode) {
        unsubscribe(session);
        String normalizedRoomCode = roomCode.toUpperCase();
        tableRoomBySessionId.put(session.getId(), normalizedRoomCode);
        addSession(tableSessionsByRoom, normalizedRoomCode, session);
    }

    public void subscribePlayer(WebSocketSession session, String roomCode, String playerId) {
        unsubscribe(session);
        String key = playerKey(roomCode, playerId);
        playerKeyBySessionId.put(session.getId(), key);
        addSession(playerSessionsByRoomAndPlayer, key, session);
    }

    public void unsubscribe(WebSocketSession session) {
        String roomCode = roomBySessionId.remove(session.getId());
        if (roomCode != null) {
            removeSession(sessionsByRoom, roomCode, session);
        }

        String tableRoomCode = tableRoomBySessionId.remove(session.getId());
        if (tableRoomCode != null) {
            removeSession(tableSessionsByRoom, tableRoomCode, session);
        }

        String playerKey = playerKeyBySessionId.remove(session.getId());
        if (playerKey != null) {
            removeSession(playerSessionsByRoomAndPlayer, playerKey, session);
        }
    }

    public void publishTableState(PublicTableState tableState) {
        String payload;
        try {
            payload = objectMapper.writeValueAsString(new TableStateMessage(tableState));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to encode table state", exception);
        }

        publishTo(tableSessionsByRoom.get(tableState.roomCode()), payload);
    }

    public void sendTableState(WebSocketSession session, PublicTableState tableState) {
        try {
            send(session, objectMapper.writeValueAsString(new TableStateMessage(tableState)));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to encode table state", exception);
        }
    }

    public void publishPlayerState(PrivatePlayerState playerState) {
        String payload;
        try {
            payload = objectMapper.writeValueAsString(new PlayerStateMessage(playerState));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to encode player state", exception);
        }

        publishTo(playerSessionsByRoomAndPlayer.get(playerKey(playerState.roomCode(), playerState.playerId())), payload);
    }

    public void sendPlayerState(WebSocketSession session, PrivatePlayerState playerState) {
        try {
            send(session, objectMapper.writeValueAsString(new PlayerStateMessage(playerState)));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to encode player state", exception);
        }
    }

    private void removeSession(
            ConcurrentHashMap<String, Set<WebSocketSession>> sessionsByKey,
            String key,
            WebSocketSession session
    ) {
        sessionsByKey.computeIfPresent(key, (ignored, sessions) -> {
            sessions.remove(session);
            return sessions.isEmpty() ? null : sessions;
        });
    }

    private void addSession(
            ConcurrentHashMap<String, Set<WebSocketSession>> sessionsByKey,
            String key,
            WebSocketSession session
    ) {
        sessionsByKey.compute(key, (ignored, sessions) -> {
            Set<WebSocketSession> updated = sessions == null ? ConcurrentHashMap.newKeySet() : sessions;
            updated.add(session);
            return updated;
        });
    }

    public void publishRoomState(PublicRoomView room) {
        String payload;
        try {
            payload = objectMapper.writeValueAsString(new RoomStateMessage(room));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to encode room state", exception);
        }

        publishTo(sessionsByRoom.get(room.code()), payload);
    }

    private void publishTo(Set<WebSocketSession> sessions, String payload) {
        if (sessions == null) {
            return;
        }

        for (WebSocketSession session : sessions) {
            send(session, payload);
        }
    }

    public void sendRoomState(WebSocketSession session, PublicRoomView room) {
        try {
            send(session, objectMapper.writeValueAsString(new RoomStateMessage(room)));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to encode room state", exception);
        }
    }

    public void sendError(WebSocketSession session, String message) {
        sendError(session, "INVALID_SUBSCRIPTION", message);
    }

    public void sendError(WebSocketSession session, String code, String message) {
        try {
            send(session, objectMapper.writeValueAsString(new ErrorMessage(code, message)));
        } catch (JsonProcessingException exception) {
            throw new IllegalStateException("Unable to encode socket error", exception);
        }
    }

    private void send(WebSocketSession session, String payload) {
        if (!session.isOpen()) {
            unsubscribe(session);
            return;
        }

        try {
            // Servlet WebSocket sessions do not support concurrent sends. REST
            // commands and subscription snapshots can arrive on separate threads.
            synchronized (session) {
                session.sendMessage(new TextMessage(payload));
            }
        } catch (IOException | IllegalStateException exception) {
            unsubscribe(session);
        }
    }

    private record RoomStateMessage(String type, PublicRoomView room) {
        private RoomStateMessage(PublicRoomView room) {
            this("room_state", room);
        }
    }

    private record TableStateMessage(String type, PublicTableState table) {
        private TableStateMessage(PublicTableState table) {
            this("table_state", table);
        }
    }

    private record PlayerStateMessage(String type, PrivatePlayerState player) {
        private PlayerStateMessage(PrivatePlayerState player) {
            this("player_state", player);
        }
    }

    private record ErrorMessage(String type, String code, String message) {
        private ErrorMessage(String code, String message) {
            this("error", code, message);
        }
    }

    private String playerKey(String roomCode, String playerId) {
        return roomCode.toUpperCase() + ":" + playerId;
    }
}
