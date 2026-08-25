package com.whosthepot.room;

import com.whosthepot.game.HandState;
import com.whosthepot.game.PrivatePlayerState;
import com.whosthepot.game.PublicTableState;
import com.whosthepot.game.BettingAction;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Consumer;

public class Room {
    private final String code;
    private final String administratorId;
    private final List<PlayerSeat> players = new ArrayList<>();
    private HandState handState;
    private int dealerButtonIndex = -1;
    private boolean completedHandApplied;

    public Room(String code, String administratorId) {
        this.code = code;
        this.administratorId = administratorId;
    }

    public String code() {
        return code;
    }

    public synchronized void addPlayer(PlayerSeat playerSeat) {
        players.add(playerSeat);
    }

    public synchronized void startHand(SecureRandom random) {
        if (handState != null && !handState.handComplete()) {
            throw new IllegalStateException("A hand is already in progress.");
        }
        List<PlayerSeat> eligible = players.stream()
                .filter(player -> player.chips() > HandState.DEFAULT_BIG_BLIND)
                .toList();
        if (eligible.size() < 2) {
            throw new IllegalStateException("At least two players are required to start a hand.");
        }
        if (dealerButtonIndex == -1) {
            dealerButtonIndex = 0;
        }
        PlayerSeat dealer = players.get(dealerButtonIndex % players.size());
        int eligibleDealerIndex = eligible.indexOf(dealer);
        if (eligibleDealerIndex < 0) eligibleDealerIndex = 0;
        handState = HandState.start(eligible, random, eligibleDealerIndex);
        completedHandApplied = false;
    }

    public synchronized void requireAdministrator(String candidateAdministratorId) {
        if (!administratorId.equals(candidateAdministratorId)) {
            throw new IllegalArgumentException("Only the table administrator can start a hand.");
        }
    }

    public synchronized PublicTableState currentTableState() {
        return handState == null ? null : handState.publicTableState(code);
    }

    public synchronized PrivatePlayerState currentPlayerState(String playerId) {
        if (handState == null) {
            return null;
        }
        return handState.privatePlayerStates(code).stream()
                .filter(state -> state.playerId().equals(playerId))
                .findFirst()
                .orElse(null);
    }

    public synchronized void act(String playerId, BettingAction action, int amount) {
        HandState hand = requireHand();
        hand.act(playerId, action, amount);
        applyCompletedHandIfNeeded(hand);
    }

    public synchronized void act(BettingActionRequest request) {
        HandState hand = requireHand();
        try {
            hand.act(request.playerId(), request.handId(), request.actionVersion(), request.action(), request.amount());
        } catch (IllegalArgumentException exception) {
            String message = exception.getMessage();
            String code = message.contains("stale") ? "STALE_ACTION"
                    : message.contains("turn") ? "OUT_OF_TURN"
                    : message.contains("amount") || message.contains("Raise") || message.contains("Bet") ? "INVALID_AMOUNT"
                    : "ILLEGAL_ACTION";
            throw new HandActionException(code, message, hand.handId(), hand.actionVersion());
        }
        applyCompletedHandIfNeeded(hand);
    }

    public synchronized String currentHandId() { return requireHand().handId(); }
    public synchronized long currentActionVersion() { return requireHand().actionVersion(); }

    public synchronized void dealFlop() {
        requireHand().dealFlop();
    }

    public synchronized void dealTurn() {
        requireHand().dealTurn();
    }

    public synchronized void dealRiver() {
        requireHand().dealRiver();
    }

    public synchronized PublicRoomView publicView() {
        return new PublicRoomView(code, players.stream().map(PlayerSeat::publicView).toList());
    }

    public synchronized void publishGameState(
            Consumer<PublicTableState> tablePublisher,
            Consumer<PrivatePlayerState> playerPublisher
    ) {
        HandState hand = requireHand();
        tablePublisher.accept(hand.publicTableState(code));
        hand.privatePlayerStates(code).forEach(playerPublisher);
    }

    private HandState requireHand() {
        if (handState == null) {
            throw new IllegalStateException("No hand has been started for room " + code + ".");
        }
        return handState;
    }

    private void applyCompletedHandIfNeeded(HandState hand) {
        if (!hand.handComplete() || completedHandApplied) {
            return;
        }

        var finalStacksByPlayerId = hand.finalStacksByPlayerId();
        for (int index = 0; index < players.size(); index++) {
            PlayerSeat player = players.get(index);
            players.set(index, new PlayerSeat(player.id(), player.name(),
                    finalStacksByPlayerId.getOrDefault(player.id(), player.chips())));
        }
        do {
            dealerButtonIndex = (dealerButtonIndex + 1) % players.size();
        } while (players.get(dealerButtonIndex).chips() <= HandState.DEFAULT_BIG_BLIND);
        completedHandApplied = true;
    }
}
