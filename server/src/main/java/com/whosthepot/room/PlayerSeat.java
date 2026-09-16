package com.whosthepot.room;

public record PlayerSeat(String id, String name, int chips, boolean available) {
    public PlayerSeat(String id, String name, int chips) {
        this(id, name, chips, true);
    }

    public PublicPlayerView publicView() {
        return new PublicPlayerView(id, name, chips);
    }
}
