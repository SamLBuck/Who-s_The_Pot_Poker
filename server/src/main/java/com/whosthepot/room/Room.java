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
        if (players.size() >= 10) {
            throw new IllegalArgumentException("This table is full (10 players maximum).");
        }
        players.add(playerSeat);
    }

    public synchronized void startHand(SecureRandom random) {
        if (handState != null && !handState.handComplete()) {
            throw rejection("HAND_ALREADY_ACTIVE", "A hand is already in progress.");
        }
        List<PlayerSeat> eligible = eligiblePlayersForAssignedBlinds();
        if (eligible.size() < 2) {
            throw rejection("INSUFFICIENT_ELIGIBLE_PLAYERS",
                    "At least two blind-eligible players are required to start a hand.");
        }
        if (dealerButtonIndex == -1) {
            dealerButtonIndex = 0;
        }
        int eligibleDealerIndex = dealerIndexIn(eligible);
        dealerButtonIndex = players.indexOf(eligible.get(eligibleDealerIndex));
        handState = HandState.start(eligible, random, eligibleDealerIndex);
        completedHandApplied = false;
    }

    public synchronized void requireAdministrator(String candidateAdministratorId) {
        if (!administratorId.equals(candidateAdministratorId)) {
            throw rejection("NOT_HOST", "Only the table administrator can start a hand.");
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
        if (hand.handComplete()) {
            throw rejection("HAND_NOT_ACTIVE", "No active hand can accept this action.");
        }
        if (!hand.handId().equals(request.handId()) || hand.actionVersion() != request.actionVersion()) {
            throw rejection("STALE_ACTION", "This action opportunity is stale.");
        }
        if (!java.util.Objects.equals(hand.currentTurnPlayerId(), request.playerId())) {
            throw rejection("OUT_OF_TURN", "It is not this player's turn.");
        }
        var opportunity = hand.privatePlayerStates(code).stream()
                .filter(state -> state.playerId().equals(request.playerId()))
                .findFirst().orElseThrow()
                .actionOpportunity();
        if (opportunity == null || !opportunity.legalActions().contains(request.action())) {
            throw rejection("ILLEGAL_ACTION", "The requested action is not currently legal.");
        }
        if (request.action() == BettingAction.BET || request.action() == BettingAction.RAISE) {
            if (opportunity.minimumTarget() == null || opportunity.maximumTarget() == null
                    || request.amount() < opportunity.minimumTarget()
                    || request.amount() > opportunity.maximumTarget()) {
                throw rejection("INVALID_AMOUNT", "The wager target is outside the permitted range.");
            }
        }
        try {
            hand.act(request.playerId(), request.handId(), request.actionVersion(), request.action(), request.amount());
        } catch (IllegalArgumentException exception) {
            throw rejection("ILLEGAL_ACTION", exception.getMessage());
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

    public void publishGameState(
            Consumer<PublicTableState> tablePublisher,
            Consumer<PrivatePlayerState> playerPublisher
    ) {
        PublicTableState tableState;
        List<PrivatePlayerState> playerStates;
        synchronized (this) {
            HandState hand = requireHand();
            tableState = hand.publicTableState(code);
            playerStates = List.copyOf(hand.privatePlayerStates(code));
        }

        tablePublisher.accept(tableState);
        playerStates.forEach(playerPublisher);
    }

    private HandState requireHand() {
        if (handState == null) {
            throw new HandActionException("HAND_NOT_ACTIVE", "No active hand exists for room " + code + ".",
                    null, null);
        }
        return handState;
    }

    private HandActionException rejection(String rejectionCode, String message) {
        return new HandActionException(rejectionCode, message,
                handState == null ? null : handState.handId(),
                handState == null ? null : handState.actionVersion());
    }

    private List<PlayerSeat> eligiblePlayersForAssignedBlinds() {
        List<PlayerSeat> eligible = new ArrayList<>(players.stream()
                .filter(PlayerSeat::available)
                .filter(player -> player.chips() > 0)
                .toList());
        boolean changed;
        do {
            changed = false;
            if (eligible.size() < 2) {
                break;
            }
            int dealer = dealerIndexIn(eligible);
            int smallBlindIndex = eligible.size() == 2 ? dealer : (dealer + 1) % eligible.size();
            int bigBlindIndex = (smallBlindIndex + 1) % eligible.size();
            PlayerSeat smallBlindSeat = eligible.get(smallBlindIndex);
            PlayerSeat bigBlindSeat = eligible.get(bigBlindIndex);
            if (smallBlindSeat.chips() <= HandState.DEFAULT_SMALL_BLIND) {
                eligible.remove(smallBlindSeat);
                changed = true;
            } else if (bigBlindSeat.chips() <= HandState.DEFAULT_BIG_BLIND) {
                eligible.remove(bigBlindSeat);
                changed = true;
            }
        } while (changed);
        return List.copyOf(eligible);
    }

    private int dealerIndexIn(List<PlayerSeat> eligible) {
        if (eligible.isEmpty()) {
            return 0;
        }
        int start = dealerButtonIndex < 0 ? 0 : dealerButtonIndex % players.size();
        for (int offset = 0; offset < players.size(); offset++) {
            PlayerSeat candidate = players.get((start + offset) % players.size());
            int index = eligible.indexOf(candidate);
            if (index >= 0) {
                return index;
            }
        }
        return 0;
    }

    private void applyCompletedHandIfNeeded(HandState hand) {
        if (!hand.handComplete() || completedHandApplied) {
            return;
        }

        var finalStacksByPlayerId = hand.finalStacksByPlayerId();
        for (int index = 0; index < players.size(); index++) {
            PlayerSeat player = players.get(index);
            players.set(index, new PlayerSeat(player.id(), player.name(),
                    finalStacksByPlayerId.getOrDefault(player.id(), player.chips()), player.available()));
        }
        do {
            dealerButtonIndex = (dealerButtonIndex + 1) % players.size();
        } while (!players.get(dealerButtonIndex).available() || players.get(dealerButtonIndex).chips() <= 0);
        completedHandApplied = true;
    }
}
