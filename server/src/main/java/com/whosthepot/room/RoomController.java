package com.whosthepot.room;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api")
public class RoomController {
    private final RoomService roomService;

    public RoomController(RoomService roomService) {
        this.roomService = roomService;
    }

    @GetMapping("/health")
    public HealthResponse health() {
        return new HealthResponse("ok");
    }

    @PostMapping("/rooms")
    @ResponseStatus(HttpStatus.CREATED)
    public CreateRoomResponse createRoom(@Valid @RequestBody CreateRoomRequest request) {
        return roomService.createRoom(request);
    }

    @PostMapping("/rooms/join")
    public JoinRoomResponse joinRoom(@Valid @RequestBody JoinRoomRequest request) {
        return roomService.joinRoom(request);
    }

    @PostMapping("/rooms/{roomCode}/hand/start")
    public HandActionResponse startHand(
            @PathVariable String roomCode,
            @Valid @RequestBody StartHandRequest request
    ) {
        return roomService.startHand(roomCode, request.administratorId());
    }

    @PostMapping("/rooms/{roomCode}/hand/action")
    public HandActionResponse act(
            @PathVariable String roomCode,
            @Valid @RequestBody BettingActionRequest request,
            @RequestHeader(value = "Authorization", required = false) String authorization
    ) {
        String token = authorization != null && authorization.startsWith("Bearer ")
                ? authorization.substring(7) : null;
        roomService.requirePlayerToken(roomCode, request.playerId(), token);
        return roomService.actAndRespond(roomCode, request);
    }
}
