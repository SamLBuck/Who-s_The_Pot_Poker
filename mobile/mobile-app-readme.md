# Who's the Pot Mobile

Flutter frontend for the same-room poker MVP.

The app supports two entry paths:

- Table display: public room/game state only.
- Player controller: public state plus the current player's private cards.

During a hand the controller renders only actions and wager bounds supplied by the server. Commands include the displayed hand/version, and rejection messages leave the displayed authoritative state unchanged. The table shows public cards, positions, pot, turn, and the final fold/showdown result; hole cards remain exclusive to their player controller until an authorized showdown reveal.

Run locally:

```sh
flutter pub get
flutter run
```
