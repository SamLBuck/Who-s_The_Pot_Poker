package com.whosthepot.room;

public class HandActionException extends RuntimeException {
    private final String code;
    private final String currentHandId;
    private final Long currentActionVersion;

    public HandActionException(String code, String message, String currentHandId, Long currentActionVersion) {
        super(message);
        this.code = code;
        this.currentHandId = currentHandId;
        this.currentActionVersion = currentActionVersion;
    }

    public String code() { return code; }
    public String currentHandId() { return currentHandId; }
    public Long currentActionVersion() { return currentActionVersion; }
}
