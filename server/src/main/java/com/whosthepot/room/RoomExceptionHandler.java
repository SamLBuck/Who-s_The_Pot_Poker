package com.whosthepot.room;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class RoomExceptionHandler {
    @ExceptionHandler(HandActionException.class)
    public ResponseEntity<ErrorResponse> handAction(HandActionException exception) {
        HttpStatus status = switch (exception.code()) {
            case "UNAUTHORIZED_PLAYER", "NOT_HOST" -> HttpStatus.FORBIDDEN;
            case "INSUFFICIENT_ELIGIBLE_PLAYERS", "ILLEGAL_ACTION", "INVALID_AMOUNT" -> HttpStatus.BAD_REQUEST;
            default -> HttpStatus.CONFLICT;
        };
        return ResponseEntity.status(status).body(new ErrorResponse(exception.code(), exception.getMessage(),
                exception.currentHandId(), exception.currentActionVersion()));
    }

    @ExceptionHandler(RoomNotFoundException.class)
    public ResponseEntity<ErrorResponse> roomNotFound(RoomNotFoundException exception) {
        return ResponseEntity.status(HttpStatus.NOT_FOUND)
                .body(new ErrorResponse("ROOM_NOT_FOUND", exception.getMessage(), null, null));
    }

    @ExceptionHandler({IllegalArgumentException.class, IllegalStateException.class})
    @ResponseStatus(HttpStatus.BAD_REQUEST)
    public ErrorResponse badRequest(RuntimeException exception) {
        return new ErrorResponse(exception.getMessage());
    }
}
