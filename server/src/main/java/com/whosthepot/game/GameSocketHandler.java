package com.whosthepot.game;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.whosthepot.room.PublicRoomView;
import com.whosthepot.room.RoomNotFoundException;
import com.whosthepot.room.RoomService;
import java.util.Locale;
import org.springframework.web.socket.CloseStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

@Component
public class GameSocketHandler extends TextWebSocketHandler {
    private final ObjectMapper objectMapper;
    private final RoomService roomService;
    private final RoomEventBroadcaster roomEventBroadcaster;

    public GameSocketHandler(
            ObjectMapper objectMapper,
            RoomService roomService,
            RoomEventBroadcaster roomEventBroadcaster
    ) {
        this.objectMapper = objectMapper;
        this.roomService = roomService;
        this.roomEventBroadcaster = roomEventBroadcaster;
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) throws Exception {
        session.sendMessage(new TextMessage("{\"type\":\"connected\"}"));
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) throws Exception {
        JsonNode payload;
        try {
            payload = objectMapper.readTree(message.getPayload());
        } catch (com.fasterxml.jackson.core.JsonProcessingException exception) {
            roomEventBroadcaster.sendError(session, "Invalid JSON message.");
            return;
        }
        if (payload == null || !payload.isObject()) {
            roomEventBroadcaster.sendError(session, "A JSON object is required.");
            return;
        }
        String type = payload.path("type").asText();

        String roomCode = payload.path("roomCode").asText("").trim().toUpperCase(Locale.US);
        if (roomCode.isBlank()) {
            roomEventBroadcaster.sendError(session, "Room code is required.");
            return;
        }

        try {
            PublicRoomView room = roomService.publicRoom(roomCode);
            switch (type) {
                case "subscribe_room" -> {
                    roomEventBroadcaster.subscribe(session, roomCode);
                    roomEventBroadcaster.sendRoomState(session, room);
                }
                case "subscribe_table" -> subscribeTable(session, roomCode);
                case "subscribe_player" -> subscribePlayer(session, payload, room);
                default -> roomEventBroadcaster.sendError(session, "Unsupported WebSocket message type.");
            }
        } catch (RoomNotFoundException exception) {
            roomEventBroadcaster.sendError(session, exception.getMessage());
        }
    }

    private void subscribeTable(WebSocketSession session, String roomCode) {
        roomEventBroadcaster.subscribeTable(session, roomCode);
        PublicTableState tableState = roomService.currentTableState(roomCode);
        if (tableState != null) {
            roomEventBroadcaster.sendTableState(session, tableState);
        }
    }

    private void subscribePlayer(WebSocketSession session, JsonNode payload, PublicRoomView room) {
        String playerId = payload.path("playerId").asText("").trim();
        if (playerId.isBlank()) {
            roomEventBroadcaster.sendError(session, "Player id is required.");
            return;
        }

        boolean playerExists = room.players().stream().anyMatch(player -> player.id().equals(playerId));
        if (!playerExists) {
            roomEventBroadcaster.sendError(session, "Player is not in this room.");
            return;
        }

        try {
            roomService.requirePlayerToken(room.code(), playerId, payload.path("playerToken").asText(""));
        } catch (com.whosthepot.room.HandActionException exception) {
            roomEventBroadcaster.sendError(session, exception.code(), exception.getMessage());
            return;
        }
        roomEventBroadcaster.subscribePlayer(session, room.code(), playerId);
        PrivatePlayerState playerState = roomService.currentPlayerState(room.code(), playerId);
        if (playerState != null) {
            roomEventBroadcaster.sendPlayerState(session, playerState);
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        roomEventBroadcaster.unsubscribe(session);
    }
}
