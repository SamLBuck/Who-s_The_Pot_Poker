# Who's the Pot — Product Decisions

**Recorded:** December 27, 2026  
**Status:** Product decision record; not a claim that features are implemented.

This is the durable reference for decisions from the product-design conversation. Distinguish **settled product decisions** from **research-informed values** and **open implementation details**.

## Settled decisions

- **Game:** Casual, same-room Texas Hold'em with virtual chips only. The app tracks stacks, bets, and pots; real-money settlement is outside the product.
- **Server:** One authoritative backend controls cards, legal actions, turns, stacks, and outcomes. Persist game state after every accepted action so interrupted hands can recover.
- **Shared display:** A live animated table client can run on a phone, laptop, or TV-connected device. It shows community cards, pot, turn, and game actions. The pot should be an engaging visual centerpiece.
- **Player controls:** Betting and folding happen on controller phones, **not** by touching the shared table display. No split-screen.
- **Joining:** QR code or room code, no account required.
- **Initial admin:** The table creator initially holds admin control. The exact admin action list is not settled.
- **Disconnects:** A disconnected player retains seat and chips. At their turn the game waits/pauses; admin may force-fold **only disconnected players**. If the admin device disconnects, pause and wait for that device to reconnect rather than silently transfer admin control.
- **Prototype configuration:** Version one uses simple predefined starting stacks and blinds; configuration can come later. **This choice is settled. The numerical defaults are not.**
- **Phone-in-the-pot rule:** A player who contributes their phone to the shared display still plays. Another player's phone, ideally the player immediately to their right, temporarily acts as a shared controller for both players. The centerpiece phone **stays in table mode**.
- **Optional shared controller:** When the table runs on a separate laptop/TV device, players can use their own phones without handoffs.

## Shared-controller handoff — intended interaction

1. During setup, identify the pot-phone owner and choose a controller-sharing partner, preferably the player to their right.
2. The partner normally sees only their own private cards and controls.
3. Before passing the phone, show a neutral, obscured privacy screen that reveals neither player's information.
4. Once the pot owner has the phone, they tap to enter their **own** private view and take their permitted action.
5. After the action, obscure the screen again before handing it back; restore the partner's own view.
6. Provide a safe way for the pot owner to peek at their cards outside their betting turn, without interfering with an active action.
7. Keep the players' identities, cards, chips, and legal actions separate on the server. Sharing a device never merges player identities.

**Status:** The shared-controller model is decided. Exact prompts, authorization, handoff timing, and usability still need design/testing.

## Research-informed choices (do not reopen the settled direction)

- **Starting stacks and blinds:** Compare established casual poker applications and choose sensible numerical defaults and stack-to-big-blind ratios. Keep the settled decision to use predefined prototype defaults.
- **Betting shortcuts:** Review established apps for preflop raise multiples, postflop pot fractions, call/raise/all-in, and custom amount entry; compare with current implementation.
- **Admin scope:** Start with sensible conventional defaults and decide whether start/pause/end, removal, and transfer controls are necessary.

## Open questions

- Exact admin permissions and whether/how admin control can transfer.
- How the borrowed controller securely accesses two separate player views, including out-of-turn card peeks.
- Automatic prompts and timing for handoffs; privacy and mistaken-action safeguards.
- The pot centerpiece's animation and visual interaction details (not betting input).
- Reconnection timeouts, session recovery, and related UX.
- Actual starting-stack/blind values and betting shortcuts after research.

## Implementation guardrails

This document records **intended behavior**, not verified current code. Before implementation, inspect the Java Spring Boot and Flutter code on `feat/mobile-device-access`, compare established poker-app behavior, identify gaps, and propose prioritized changes. **Do not change gameplay code without explicit approval.**
