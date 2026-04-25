package com.whosthepot.room;

public record PlayerSeat(String id, String name, int chips) {
    public PublicPlayerView publicView() {
        return new PublicPlayerView(id, name, chips);
    }
}
