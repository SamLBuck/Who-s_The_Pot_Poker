package com.whosthepot.room;

import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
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
        roomService.startHand(roomCode, request.administratorId());
        return new HandActionResponse(roomCode.toUpperCase(), "start");
    }

    @PostMapping("/rooms/{roomCode}/hand/flop")
    public HandActionResponse dealFlop(@PathVariable String roomCode) {
        roomService.dealFlop(roomCode);
        return new HandActionResponse(roomCode.toUpperCase(), "flop");
    }

    @PostMapping("/rooms/{roomCode}/hand/turn")
    public HandActionResponse dealTurn(@PathVariable String roomCode) {
        roomService.dealTurn(roomCode);
        return new HandActionResponse(roomCode.toUpperCase(), "turn");
    }

    @PostMapping("/rooms/{roomCode}/hand/river")
    public HandActionResponse dealRiver(@PathVariable String roomCode) {
        roomService.dealRiver(roomCode);
        return new HandActionResponse(roomCode.toUpperCase(), "river");
    }

    @PostMapping("/rooms/{roomCode}/hand/action")
    public HandActionResponse act(
            @PathVariable String roomCode,
            @Valid @RequestBody BettingActionRequest request
    ) {
        roomService.act(roomCode, request);
        return new HandActionResponse(roomCode.toUpperCase(), request.action().name().toLowerCase());
    }
}
