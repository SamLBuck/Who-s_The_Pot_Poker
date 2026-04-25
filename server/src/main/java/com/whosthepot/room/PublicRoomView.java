package com.whosthepot.room;

import java.util.List;

public record PublicRoomView(String code, List<PublicPlayerView> players) {
}
