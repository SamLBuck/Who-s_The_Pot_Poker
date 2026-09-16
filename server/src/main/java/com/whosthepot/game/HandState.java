package com.whosthepot.game;

import com.whosthepot.room.PlayerSeat;
import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

public class HandState {
    public static final int DEFAULT_SMALL_BLIND = 5;
    public static final int DEFAULT_BIG_BLIND = 10;
    public static final String NO_SIDE_POTS_LIMITATION =
            "All-in and side pots are not implemented yet; players must have enough chips for each action.";

    private final Deck deck;
    private final List<PlayerSeat> seats;
    private final Map<String, PlayerGameState> playersById;
    private final List<Card> communityCards = new ArrayList<>();
    private final int dealerIndex;
    private final int smallBlind;
    private final int bigBlind;
    private final PokerHandEvaluator handEvaluator = new PokerHandEvaluator();
    private final String handId = UUID.randomUUID().toString();
    private long actionVersion;
    private BettingStreet street = BettingStreet.PREFLOP;
    private int currentTurnIndex;
    private int currentBet;
    private int pot;
    private boolean handComplete;
    private String winnerPlayerId;
    private List<String> winnerPlayerIds = List.of();
    private String winnerSummary;
    private int lastFullRaiseIncrement;
    private HandResult result;

    private HandState(
            Deck deck,
            List<PlayerSeat> seats,
            Map<String, PlayerGameState> playersById,
            int dealerIndex,
            int smallBlind,
            int bigBlind
    ) {
        this.deck = deck;
        this.seats = seats;
        this.playersById = playersById;
        this.dealerIndex = dealerIndex;
        this.smallBlind = smallBlind;
        this.bigBlind = bigBlind;
    }

    public static HandState start(List<PlayerSeat> players, SecureRandom random, int dealerIndex) {
        return start(players, Deck.shuffled(random), dealerIndex);
    }

    static HandState start(List<PlayerSeat> players, Deck deck, int dealerIndex) {
        if (players.size() < 2) {
            throw new IllegalStateException("At least two players are required to start a hand.");
        }

        List<PlayerSeat> seats = List.copyOf(players);
        Map<String, PlayerGameState> playersById = new LinkedHashMap<>();

        for (PlayerSeat player : seats) {
            playersById.put(player.id(), new PlayerGameState(player.id(), player.chips()));
        }

        for (int cardIndex = 0; cardIndex < 2; cardIndex++) {
            for (PlayerGameState playerState : playersById.values()) {
                playerState.addHoleCard(deck.dealOne());
            }
        }

        HandState hand = new HandState(
                deck,
                seats,
                playersById,
                dealerIndex,
                DEFAULT_SMALL_BLIND,
                DEFAULT_BIG_BLIND
        );
        hand.postBlinds();
        hand.lastFullRaiseIncrement = hand.bigBlind;
        return hand;
    }

    public void act(String playerId, String expectedHandId, long expectedActionVersion, BettingAction action, int amount) {
        if (!handId.equals(expectedHandId) || actionVersion != expectedActionVersion) {
            throw new IllegalArgumentException("This action opportunity is stale.");
        }
        act(playerId, action, amount);
    }

    public void act(String playerId, BettingAction action, int amount) {
        ensureInProgress();
        PlayerGameState player = requirePlayer(playerId);
        if (!currentTurnPlayerId().equals(playerId)) {
            throw new IllegalArgumentException("It is not this player's turn.");
        }
        if (player.folded()) {
            throw new IllegalArgumentException("Folded players cannot act.");
        }

        switch (action) {
            case FOLD -> player.fold();
            case CHECK -> check(player);
            case CALL -> call(player);
            case BET -> bet(player, amount);
            case RAISE -> raise(player, amount);
        }

        if (activePlayerCount() == 1) {
            completeWithLastActivePlayer();
            actionVersion++;
            return;
        }

        if (bettingRoundComplete()) {
            advanceStreet();
        } else {
            currentTurnIndex = nextActiveIndex(currentTurnIndex);
        }
        actionVersion++;
    }

    public void dealFlop() {
        if (street != BettingStreet.PREFLOP || !communityCards.isEmpty()) {
            throw new IllegalStateException("The flop cannot be dealt now.");
        }
        dealFlopCards();
        beginStreet(BettingStreet.FLOP);
    }

    public void dealTurn() {
        if (street != BettingStreet.FLOP || communityCards.size() != 3) {
            throw new IllegalStateException("The turn cannot be dealt now.");
        }
        communityCards.add(deck.dealOne());
        beginStreet(BettingStreet.TURN);
    }

    public void dealRiver() {
        if (street != BettingStreet.TURN || communityCards.size() != 4) {
            throw new IllegalStateException("The river cannot be dealt now.");
        }
        communityCards.add(deck.dealOne());
        beginStreet(BettingStreet.RIVER);
    }

    public PublicTableState publicTableState(String roomCode) {
        List<PublicPlayerGameState> publicPlayers = seats.stream()
                .map(seat -> {
                    PlayerGameState player = playersById.get(seat.id());
                    return new PublicPlayerGameState(
                            seat.id(),
                            seat.name(),
                            player.stack(),
                            player.streetBet(),
                            player.totalCommitted(),
                            player.folded(),
                            !handComplete && seat.id().equals(currentTurnPlayerId())
                    );
                })
                .toList();

        return new PublicTableState(
                roomCode,
                handId,
                actionVersion,
                publicPlayers,
                List.copyOf(communityCards),
                street.name().toLowerCase(),
                seats.get(dealerIndex).id(),
                seats.get(smallBlindIndex()).id(),
                seats.get(nextSeatIndex(smallBlindIndex())).id(),
                handComplete ? null : currentTurnPlayerId(),
                smallBlind,
                bigBlind,
                currentBet,
                pot,
                handComplete,
                winnerPlayerId,
                winnerPlayerIds,
                winnerSummary,
                NO_SIDE_POTS_LIMITATION,
                result
        );
    }

    public List<PrivatePlayerState> privatePlayerStates(String roomCode) {
        return playersById.values().stream()
                .map(player -> new PrivatePlayerState(
                        roomCode,
                        player.playerId(),
                        handId,
                        actionVersion,
                        List.copyOf(player.holeCards()),
                        List.copyOf(communityCards),
                        street.name().toLowerCase(),
                        player.stack(),
                        player.streetBet(),
                        Math.max(0, currentBet - player.streetBet()),
                        player.folded(),
                        !handComplete && player.playerId().equals(currentTurnPlayerId()),
                        pot,
                        handComplete,
                        !handComplete && player.playerId().equals(currentTurnPlayerId()) ? actionOpportunity(player) : null,
                        result
                ))
                .toList();
    }

    public int pot() {
        return pot;
    }

    public int currentBet() {
        return currentBet;
    }

    public String handId() { return handId; }

    public long actionVersion() { return actionVersion; }

    public String currentTurnPlayerId() {
        if (handComplete) {
            return null;
        }
        return seats.get(currentTurnIndex).id();
    }

    public String dealerButtonPlayerId() {
        return seats.get(dealerIndex).id();
    }

    public BettingStreet street() {
        return street;
    }

    public boolean handComplete() {
        return handComplete;
    }

    public PlayerGameState player(String playerId) {
        return requirePlayer(playerId);
    }

    public Map<String, Integer> finalStacksByPlayerId() {
        if (!handComplete) {
            throw new IllegalStateException("This hand is not complete.");
        }

        Map<String, Integer> stacks = new LinkedHashMap<>();
        playersById.forEach((playerId, player) -> stacks.put(playerId, player.stack()));
        return stacks;
    }

    private void postBlinds() {
        int smallBlindIndex = smallBlindIndex();
        int bigBlindIndex = nextSeatIndex(smallBlindIndex);
        postBlind(smallBlindIndex, smallBlind);
        postBlind(bigBlindIndex, bigBlind);
        currentBet = bigBlind;
        currentTurnIndex = seats.size() == 2 ? smallBlindIndex : nextSeatIndex(bigBlindIndex);
    }

    private int smallBlindIndex() {
        return seats.size() == 2 ? dealerIndex : nextSeatIndex(dealerIndex);
    }

    private void postBlind(int seatIndex, int blind) {
        PlayerGameState player = playersById.get(seats.get(seatIndex).id());
        player.commitChips(blind);
        pot += blind;
    }

    private void check(PlayerGameState player) {
        if (player.streetBet() != currentBet) {
            throw new IllegalArgumentException("Cannot check while facing a bet.");
        }
        player.markActed();
    }

    private void call(PlayerGameState player) {
        int chipsToCall = currentBet - player.streetBet();
        if (chipsToCall <= 0) {
            throw new IllegalArgumentException("There is no bet to call.");
        }
        commit(player, chipsToCall);
        player.markActed();
    }

    private void bet(PlayerGameState player, int amount) {
        if (currentBet != 0) {
            throw new IllegalArgumentException("Use raise when a bet already exists.");
        }
        if (amount < bigBlind) {
            throw new IllegalArgumentException("Bet must be at least the big blind.");
        }
        commit(player, amount);
        currentBet = amount;
        lastFullRaiseIncrement = amount;
        markOnlyRaiserActed(player);
    }

    private void raise(PlayerGameState player, int amount) {
        if (currentBet == 0) {
            throw new IllegalArgumentException("Use bet when no bet exists.");
        }
        int increment = amount - currentBet;
        if (increment < lastFullRaiseIncrement) {
            throw new IllegalArgumentException("Raise does not meet the minimum full-raise increment.");
        }
        int chipsToCommit = amount - player.streetBet();
        commit(player, chipsToCommit);
        currentBet = amount;
        lastFullRaiseIncrement = increment;
        markOnlyRaiserActed(player);
    }

    private void commit(PlayerGameState player, int chips) {
        player.commitChips(chips);
        pot += chips;
    }

    private void markOnlyRaiserActed(PlayerGameState actingPlayer) {
        playersById.values().forEach(PlayerGameState::clearAction);
        actingPlayer.markActed();
    }

    private boolean bettingRoundComplete() {
        return playersById.values().stream()
                .filter(player -> !player.folded())
                .allMatch(player -> player.acted() && player.streetBet() == currentBet);
    }

    private void advanceStreet() {
        if (street == BettingStreet.PREFLOP) {
            dealFlopCards();
            beginStreet(BettingStreet.FLOP);
        } else if (street == BettingStreet.FLOP) {
            communityCards.add(deck.dealOne());
            beginStreet(BettingStreet.TURN);
        } else if (street == BettingStreet.TURN) {
            communityCards.add(deck.dealOne());
            beginStreet(BettingStreet.RIVER);
        } else {
            completeShowdown();
        }
    }

    private void dealFlopCards() {
        communityCards.add(deck.dealOne());
        communityCards.add(deck.dealOne());
        communityCards.add(deck.dealOne());
    }

    private void beginStreet(BettingStreet nextStreet) {
        street = nextStreet;
        currentBet = 0;
        lastFullRaiseIncrement = bigBlind;
        playersById.values().forEach(PlayerGameState::resetForNextStreet);
        currentTurnIndex = nextActiveIndex(dealerIndex);
    }

    private void completeWithLastActivePlayer() {
        handComplete = true;
        winnerPlayerId = playersById.values().stream()
                .filter(player -> !player.folded())
                .findFirst()
                .map(PlayerGameState::playerId)
                .orElse(null);
        winnerPlayerIds = winnerPlayerId == null ? List.of() : List.of(winnerPlayerId);
        if (winnerPlayerId != null) {
            PlayerGameState winner = requirePlayer(winnerPlayerId);
            winner.awardChips(pot);
            winnerSummary = playerName(winnerPlayerId) + " wins " + pot + " chips.";
            result = new HandResult("FOLD_WIN", List.of(new HandResult.Award(winnerPlayerId, pot)), winnerSummary,
                    List.copyOf(communityCards), List.of());
            pot = 0;
        }
        currentTurnIndex = -1;
    }

    private void completeShowdown() {
        Map<String, PokerHandRank> ranksByPlayer = new LinkedHashMap<>();
        playersById.values().stream()
                .filter(player -> !player.folded())
                .forEach(player -> {
                    List<Card> sevenCards = new ArrayList<>(player.holeCards());
                    sevenCards.addAll(communityCards);
                    ranksByPlayer.put(player.playerId(), handEvaluator.bestOfSeven(sevenCards));
                });

        PokerHandRank bestRank = ranksByPlayer.values().stream()
                .max(PokerHandRank::compareTo)
                .orElseThrow(() -> new IllegalStateException("No active players remain."));

        winnerPlayerIds = ranksByPlayer.entrySet().stream()
                .filter(entry -> entry.getValue().compareTo(bestRank) == 0)
                .map(Map.Entry::getKey)
                .toList();
        winnerPlayerId = winnerPlayerIds.getFirst();

        int share = pot / winnerPlayerIds.size();
        int remainder = pot % winnerPlayerIds.size();
        int awardedPot = pot;
        for (String winnerId : winnerPlayerIds) {
            requirePlayer(winnerId).awardChips(share);
        }
        distributeOddChipsFromDealerLeft(remainder);

        winnerSummary = buildWinnerSummary(winnerPlayerIds, bestRank, awardedPot);
        List<HandResult.Award> awards = new ArrayList<>();
        for (String winnerId : winnerPlayerIds) {
            int clockwiseRemainder = oddChipAwardedTo(winnerId, awardedPot % winnerPlayerIds.size()) ? 1 : 0;
            awards.add(new HandResult.Award(winnerId, share + clockwiseRemainder));
        }
        List<HandResult.RevealedHand> reveals = ranksByPlayer.entrySet().stream()
                .map(entry -> new HandResult.RevealedHand(entry.getKey(), List.copyOf(requirePlayer(entry.getKey()).holeCards()),
                        handLabel(entry.getValue().category())))
                .toList();
        result = new HandResult("SHOWDOWN", awards, winnerSummary, List.copyOf(communityCards), reveals);
        pot = 0;
        handComplete = true;
        currentTurnIndex = -1;
    }

    private boolean oddChipAwardedTo(String playerId, int remainder) {
        int index = dealerIndex;
        while (remainder-- > 0) {
            do { index = nextSeatIndex(index); } while (!winnerPlayerIds.contains(seats.get(index).id()));
            if (seats.get(index).id().equals(playerId)) return true;
        }
        return false;
    }

    private ActionOpportunity actionOpportunity(PlayerGameState player) {
        int toCall = Math.max(0, currentBet - player.streetBet());
        List<BettingAction> actions = new ArrayList<>();
        actions.add(BettingAction.FOLD);
        if (toCall == 0) actions.add(BettingAction.CHECK);
        if (toCall > 0 && toCall < player.stack()) actions.add(BettingAction.CALL);
        int maximum = player.streetBet() + player.stack() - 1;
        Integer minimum = null;
        if (currentBet == 0 && maximum >= bigBlind) {
            actions.add(BettingAction.BET);
            minimum = bigBlind;
        } else if (currentBet > 0 && maximum >= currentBet + lastFullRaiseIncrement) {
            actions.add(BettingAction.RAISE);
            minimum = currentBet + lastFullRaiseIncrement;
        }
        return new ActionOpportunity(handId, actionVersion, List.copyOf(actions), toCall, minimum,
                minimum == null ? null : maximum);
    }

    private void distributeOddChipsFromDealerLeft(int remainder) {
        if (remainder == 0) {
            return;
        }

        int index = dealerIndex;
        while (remainder > 0) {
            index = nextSeatIndex(index);
            String playerId = seats.get(index).id();
            if (winnerPlayerIds.contains(playerId)) {
                requirePlayer(playerId).awardChips(1);
                remainder--;
            }
        }
    }

    private String buildWinnerSummary(List<String> winners, PokerHandRank rank, int awardedPot) {
        String names = winners.stream().map(this::playerName).reduce((first, second) -> first + " and " + second).orElse("");
        if (winners.size() > 2) {
            names = String.join(", ", winners.stream().limit(winners.size() - 1).map(this::playerName).toList())
                    + ", and "
                    + playerName(winners.getLast());
        }

        String action = winners.size() == 1 ? "wins" : "split";
        return names + " " + action + " " + awardedPot + " chips with " + handLabel(rank.category()) + ".";
    }

    private String handLabel(PokerHandRank.Category category) {
        return switch (category) {
            case HIGH_CARD -> "high card";
            case ONE_PAIR -> "one pair";
            case TWO_PAIR -> "two pair";
            case THREE_OF_A_KIND -> "three of a kind";
            case STRAIGHT -> "a straight";
            case FLUSH -> "a flush";
            case FULL_HOUSE -> "a full house";
            case FOUR_OF_A_KIND -> "four of a kind";
            case STRAIGHT_FLUSH -> "a straight flush";
        };
    }

    private String playerName(String playerId) {
        return seats.stream()
                .filter(seat -> seat.id().equals(playerId))
                .findFirst()
                .map(PlayerSeat::name)
                .orElse(playerId);
    }

    private int activePlayerCount() {
        return (int) playersById.values().stream().filter(player -> !player.folded()).count();
    }

    private int nextActiveIndex(int fromIndex) {
        int index = fromIndex;
        for (int checked = 0; checked < seats.size(); checked++) {
            index = nextSeatIndex(index);
            if (!playersById.get(seats.get(index).id()).folded()) {
                return index;
            }
        }
        throw new IllegalStateException("No active players remain.");
    }

    private int nextSeatIndex(int fromIndex) {
        return (fromIndex + 1) % seats.size();
    }

    private PlayerGameState requirePlayer(String playerId) {
        PlayerGameState player = playersById.get(playerId);
        if (player == null) {
            throw new IllegalArgumentException("Player is not in this hand.");
        }
        return player;
    }

    private void ensureInProgress() {
        if (handComplete) {
            throw new IllegalStateException("This hand is complete.");
        }
    }
}
