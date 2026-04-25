# Who's the Pot

Who's the Pot is a casual same-room Texas Hold'em tool for friends.

One phone acts as the public table display. Other phones act as private player
controllers. The MVP uses private rooms, fake chips, no accounts, and in-memory
backend state.

## Project Layout

- `server/` - Spring Boot Java backend. Authoritative room and game state lives here.
- `mobile/` - Flutter frontend for both table display and player controller modes.
- `infrastructure/` - Existing deployment/infrastructure placeholder. Not required for MVP local play.
- `website/` - Existing website placeholder. Not required for MVP local play.

## MVP Architecture Rules

- Backend determines winners, cards, chip movement, and legal actions.
- Table clients receive public game state only.
- Player clients receive public game state plus only their own private cards.
- No player client receives another player's hole cards.
- State is in-memory for the MVP.

## Local Development

Backend:

```sh
cd server
mvn spring-boot:run
```

Flutter:

```sh
cd mobile
flutter pub get
flutter run
```

Default local backend URL:

```text
http://localhost:8080
ws://localhost:8080/ws
```

This README would normally document whatever steps are necessary to get your application up and running.

### How do I get set up? ###

* Summary of set up
* Configuration
* Dependencies
* Database configuration
* How to run tests
* Deployment instructions

### Contribution guidelines ###

* Writing tests
* Code review
* Other guidelines

### Who do I talk to? ###

* Repo owner or admin
* Other community or team contact
