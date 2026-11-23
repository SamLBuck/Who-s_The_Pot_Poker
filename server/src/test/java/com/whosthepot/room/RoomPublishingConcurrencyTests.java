package com.whosthepot.room;

import static java.util.concurrent.TimeUnit.SECONDS;
import static org.assertj.core.api.Assertions.assertThat;

import java.security.SecureRandom;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.Executors;
import org.junit.jupiter.api.Test;

class RoomPublishingConcurrencyTests {
    @Test
    void slowPublisherDoesNotHoldTheRoomMonitor() throws Exception {
        Room room = new Room("ROOM", "admin");
        room.addPlayer(new PlayerSeat("p1", "Ava", 1000));
        room.addPlayer(new PlayerSeat("p2", "Ben", 1000));
        room.startHand(new SecureRandom());

        CountDownLatch publishingStarted = new CountDownLatch(1);
        CountDownLatch releasePublisher = new CountDownLatch(1);
        var executor = Executors.newFixedThreadPool(2);
        try {
            var publishing = executor.submit(() -> room.publishGameState(tableState -> {
                publishingStarted.countDown();
                await(releasePublisher);
            }, ignored -> {
            }));

            assertThat(publishingStarted.await(1, SECONDS)).isTrue();
            var concurrentSnapshot = executor.submit(room::currentTableState);
            assertThat(concurrentSnapshot.get(1, SECONDS)).isNotNull();

            releasePublisher.countDown();
            publishing.get(1, SECONDS);
        } finally {
            releasePublisher.countDown();
            executor.shutdownNow();
        }
    }

    private void await(CountDownLatch latch) {
        try {
            latch.await();
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            throw new IllegalStateException("Publisher interrupted", exception);
        }
    }
}
