package com.whosthepot.game;

import java.util.List;

public record PokerHandRank(Category category, List<Integer> kickers) implements Comparable<PokerHandRank> {
    public enum Category {
        HIGH_CARD,
        ONE_PAIR,
        TWO_PAIR,
        THREE_OF_A_KIND,
        STRAIGHT,
        FLUSH,
        FULL_HOUSE,
        FOUR_OF_A_KIND,
        STRAIGHT_FLUSH
    }

    public PokerHandRank {
        kickers = List.copyOf(kickers);
    }

    @Override
    public int compareTo(PokerHandRank other) {
        int categoryComparison = Integer.compare(category.ordinal(), other.category.ordinal());
        if (categoryComparison != 0) {
            return categoryComparison;
        }

        int comparedKickers = Math.min(kickers.size(), other.kickers.size());
        for (int index = 0; index < comparedKickers; index++) {
            int kickerComparison = Integer.compare(kickers.get(index), other.kickers.get(index));
            if (kickerComparison != 0) {
                return kickerComparison;
            }
        }
        return Integer.compare(kickers.size(), other.kickers.size());
    }
}
