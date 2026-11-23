package com.whosthepot.room;

import com.whosthepot.game.RoomEventBroadcaster;
import java.security.SecureRandom;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Service;

@Service
public class RoomService {
    private static final String ROOM_CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
    private static final int STARTING_CHIPS = 1000;

    private final SecureRandom random = new SecureRandom();
    private final Map<String, Room> roomsByCode = new ConcurrentHashMap<>();
    private final RoomEventBroadcaster roomEventBroadcaster;
    private final Map<String, String> playerTokens = new ConcurrentHashMap<>();

    public RoomService(RoomEventBroadcaster roomEventBroadcaster) {
        this.roomEventBroadcaster = roomEventBroadcaster;
    }

    public CreateRoomResponse createRoom(CreateRoomRequest request) {
        String roomCode = nextRoomCode();
        String administratorId = UUID.randomUUID().toString();
        Room room = new Room(roomCode, administratorId);
        roomsByCode.put(roomCode, room);
        PublicRoomView publicRoom = room.publicView();
        roomEventBroadcaster.publishRoomState(publicRoom);
        return new CreateRoomResponse(roomCode, administratorId, publicRoom);
    }

    public JoinRoomResponse joinRoom(JoinRoomRequest request) {
        Room room = roomsByCode.get(request.roomCode().toUpperCase());
        if (room == null) {
            throw new RoomNotFoundException(request.roomCode());
        }

        String playerId = UUID.randomUUID().toString();
        room.addPlayer(new PlayerSeat(playerId, request.playerName(), STARTING_CHIPS));
        PublicRoomView publicRoom = room.publicView();
        roomEventBroadcaster.publishRoomState(publicRoom);
        String playerToken = UUID.randomUUID().toString();
        playerTokens.put(room.code() + ":" + playerId, playerToken);
        return new JoinRoomResponse(room.code(), playerId, playerToken, publicRoom);
    }

    public void requirePlayerToken(String roomCode, String playerId, String token) {
        Room room = requireRoom(roomCode);
        String expected = playerTokens.get(room.code() + ":" + playerId);
        if (expected == null || token == null || !java.security.MessageDigest.isEqual(
                expected.getBytes(java.nio.charset.StandardCharsets.UTF_8),
                token.getBytes(java.nio.charset.StandardCharsets.UTF_8))) {
            throw new HandActionException("UNAUTHORIZED_PLAYER", "Player credentials are invalid. Join the room again.", null, null);
        }
    }

    public PublicRoomView publicRoom(String roomCode) {
        return requireRoom(roomCode).publicView();
    }

    public HandActionResponse startHand(String roomCode, String administratorId) {
        Room room = requireRoom(roomCode);
        room.requireAdministrator(administratorId);
        room.startHand(random);
        publishGameState(room);
        return new HandActionResponse(room.code(), room.currentHandId(), room.currentActionVersion(), "start");
    }

    public com.whosthepot.game.PublicTableState currentTableState(String roomCode) {
        return requireRoom(roomCode).currentTableState();
    }

    public com.whosthepot.game.PrivatePlayerState currentPlayerState(String roomCode, String playerId) {
        return requireRoom(roomCode).currentPlayerState(playerId);
    }

    public void dealFlop(String roomCode) {
        Room room = requireRoom(roomCode);
        room.dealFlop();
        publishGameState(room);
    }

    public void dealTurn(String roomCode) {
        Room room = requireRoom(roomCode);
        room.dealTurn();
        publishGameState(room);
    }

    public void dealRiver(String roomCode) {
        Room room = requireRoom(roomCode);
        room.dealRiver();
        publishGameState(room);
    }

    public void act(String roomCode, BettingActionRequest request) {
        Room room = requireRoom(roomCode);
        room.act(request);
        publishGameState(room);
    }

    public HandActionResponse actAndRespond(String roomCode, BettingActionRequest request) {
        Room room = requireRoom(roomCode);
        room.act(request);
        publishGameState(room);
        return new HandActionResponse(room.code(), room.currentHandId(), request.actionVersion(),
                request.action().name().toLowerCase());
    }

    private void publishGameState(Room room) {
        room.publishGameState(
                roomEventBroadcaster::publishTableState,
                roomEventBroadcaster::publishPlayerState
        );
    }

    private Room requireRoom(String roomCode) {
        Room room = roomsByCode.get(roomCode.toUpperCase());
        if (room == null) {
            throw new RoomNotFoundException(roomCode);
        }
        return room;
    }

    private String nextRoomCode() {
        String code;
        do {
            StringBuilder builder = new StringBuilder();
            for (int index = 0; index < 6; index++) {
                builder.append(ROOM_CODE_CHARS.charAt(random.nextInt(ROOM_CODE_CHARS.length())));
            }
            code = builder.toString();
        } while (roomsByCode.containsKey(code));
        return code;
    }
}
