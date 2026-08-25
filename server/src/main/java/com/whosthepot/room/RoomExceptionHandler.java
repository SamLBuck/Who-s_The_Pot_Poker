package com.whosthepot.room;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class RoomExceptionHandler {
    @ExceptionHandler(HandActionException.class)
    @ResponseStatus(HttpStatus.CONFLICT)
    public ErrorResponse handAction(HandActionException exception) {
        return new ErrorResponse(exception.code(), exception.getMessage(), exception.currentHandId(), exception.currentActionVersion());
    }

    @ExceptionHandler({IllegalArgumentException.class, IllegalStateException.class})
    @ResponseStatus(HttpStatus.BAD_REQUEST)
    public ErrorResponse badRequest(RuntimeException exception) {
        return new ErrorResponse(exception.getMessage());
    }
}
