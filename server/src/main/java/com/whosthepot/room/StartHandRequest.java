package com.whosthepot.room;

import jakarta.validation.constraints.NotBlank;

public record StartHandRequest(@NotBlank String administratorId) {
    @Override
    public String toString() {
        return "StartHandRequest[administratorId=REDACTED]";
    }
}
