package com.whosthepot.game;

import java.util.List;

public record ActionOpportunity(
        String handId,
        long actionVersion,
        List<BettingAction> legalActions,
        int amountToCall,
        Integer minimumTarget,
        Integer maximumTarget
) {
}
