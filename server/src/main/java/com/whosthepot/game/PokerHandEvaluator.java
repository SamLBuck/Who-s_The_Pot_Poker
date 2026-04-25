package com.whosthepot.game;

import com.whosthepot.game.PokerHandRank.Category;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class PokerHandEvaluator {
    private static final int HAND_SIZE = 5;
    private static final int SEVEN_CARD_COUNT = 7;

    public PokerHandRank bestOfSeven(List<Card> cards) {
        if (cards.size() != SEVEN_CARD_COUNT) {
            throw new IllegalArgumentException("Exactly seven cards are required for showdown.");
        }

        PokerHandRank best = null;
        for (int first = 0; first < cards.size() - 4; first++) {
            for (int second = first + 1; second < cards.size() - 3; second++) {
                for (int third = second + 1; third < cards.size() - 2; third++) {
                    for (int fourth = third + 1; fourth < cards.size() - 1; fourth++) {
                        for (int fifth = fourth + 1; fifth < cards.size(); fifth++) {
                            PokerHandRank rank = evaluateFive(List.of(
                                    cards.get(first),
                                    cards.get(second),
                                    cards.get(third),
                                    cards.get(fourth),
                                    cards.get(fifth)
                            ));
                            if (best == null || rank.compareTo(best) > 0) {
                                best = rank;
                            }
                        }
                    }
                }
            }
        }
        return best;
    }

    PokerHandRank evaluateFive(List<Card> cards) {
        if (cards.size() != HAND_SIZE) {
            throw new IllegalArgumentException("Exactly five cards are required.");
        }

        boolean flush = cards.stream().map(Card::suit).distinct().count() == 1;
        List<Integer> ranksDescending = cards.stream()
                .map(card -> rankValue(card.rank()))
                .sorted(Comparator.reverseOrder())
                .toList();
        Integer straightHighCard = straightHighCard(ranksDescending);

        if (flush && straightHighCard != null) {
            return new PokerHandRank(Category.STRAIGHT_FLUSH, List.of(straightHighCard));
        }

        Map<Integer, Integer> countsByRank = new HashMap<>();
        ranksDescending.forEach(rank -> countsByRank.merge(rank, 1, Integer::sum));

        List<Map.Entry<Integer, Integer>> groups = new ArrayList<>(countsByRank.entrySet());
        groups.sort(Comparator
                .<Map.Entry<Integer, Integer>>comparingInt(Map.Entry::getValue)
                .reversed()
                .thenComparing(Map.Entry.comparingByKey(Comparator.reverseOrder())));

        if (groups.getFirst().getValue() == 4) {
            return new PokerHandRank(Category.FOUR_OF_A_KIND, List.of(groups.getFirst().getKey(), groups.get(1).getKey()));
        }

        if (groups.getFirst().getValue() == 3 && groups.get(1).getValue() == 2) {
            return new PokerHandRank(Category.FULL_HOUSE, List.of(groups.getFirst().getKey(), groups.get(1).getKey()));
        }

        if (flush) {
            return new PokerHandRank(Category.FLUSH, ranksDescending);
        }

        if (straightHighCard != null) {
            return new PokerHandRank(Category.STRAIGHT, List.of(straightHighCard));
        }

        if (groups.getFirst().getValue() == 3) {
            List<Integer> kickers = new ArrayList<>();
            kickers.add(groups.getFirst().getKey());
            groups.stream()
                    .filter(group -> group.getValue() == 1)
                    .map(Map.Entry::getKey)
                    .sorted(Comparator.reverseOrder())
                    .forEach(kickers::add);
            return new PokerHandRank(Category.THREE_OF_A_KIND, kickers);
        }

        if (groups.getFirst().getValue() == 2 && groups.get(1).getValue() == 2) {
            int highPair = Math.max(groups.getFirst().getKey(), groups.get(1).getKey());
            int lowPair = Math.min(groups.getFirst().getKey(), groups.get(1).getKey());
            int kicker = groups.stream()
                    .filter(group -> group.getValue() == 1)
                    .map(Map.Entry::getKey)
                    .findFirst()
                    .orElseThrow();
            return new PokerHandRank(Category.TWO_PAIR, List.of(highPair, lowPair, kicker));
        }

        if (groups.getFirst().getValue() == 2) {
            List<Integer> kickers = new ArrayList<>();
            kickers.add(groups.getFirst().getKey());
            groups.stream()
                    .filter(group -> group.getValue() == 1)
                    .map(Map.Entry::getKey)
                    .sorted(Comparator.reverseOrder())
                    .forEach(kickers::add);
            return new PokerHandRank(Category.ONE_PAIR, kickers);
        }

        return new PokerHandRank(Category.HIGH_CARD, ranksDescending);
    }

    private Integer straightHighCard(List<Integer> ranksDescending) {
        List<Integer> uniqueRanks = new ArrayList<>(ranksDescending.stream().distinct().toList());
        if (uniqueRanks.size() != HAND_SIZE) {
            return null;
        }
        if (uniqueRanks.equals(List.of(14, 5, 4, 3, 2))) {
            return 5;
        }

        for (int index = 0; index < uniqueRanks.size() - 1; index++) {
            if (uniqueRanks.get(index) - uniqueRanks.get(index + 1) != 1) {
                return null;
            }
        }
        return uniqueRanks.getFirst();
    }

    private int rankValue(Card.Rank rank) {
        return switch (rank) {
            case TWO -> 2;
            case THREE -> 3;
            case FOUR -> 4;
            case FIVE -> 5;
            case SIX -> 6;
            case SEVEN -> 7;
            case EIGHT -> 8;
            case NINE -> 9;
            case TEN -> 10;
            case JACK -> 11;
            case QUEEN -> 12;
            case KING -> 13;
            case ACE -> 14;
        };
    }
}
