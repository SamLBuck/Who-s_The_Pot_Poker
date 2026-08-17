package com.whosthepot.room;

import jakarta.validation.constraints.NotBlank;

public record StartHandRequest(@NotBlank String administratorId) {
}
