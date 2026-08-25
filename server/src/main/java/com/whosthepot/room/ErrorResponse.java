package com.whosthepot.room;

public record ErrorResponse(String code, String message, String currentHandId, Long currentActionVersion) {
    public ErrorResponse(String message) {
        this("INVALID_REQUEST", message, null, null);
    }
}
