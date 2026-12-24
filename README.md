# Darts Score

An iPhone and iPad app for keeping darts scores the way a match is actually played: choose the match rules, tap the board where each dart landed, watch the visit add up, then see that total come off the player's remaining score.

## Features

- Start screen for players, starting score, double-to-win, and best-of length.
- Visual dartboard. Tap a bed to score singles, doubles, triples, the outer bull, the bullseye, or a miss.
- Standard 501 scoring, with 301 and 701 available when a match starts.
- Each visit shows the three darts, the visit total, and the remaining score after subtraction.
- Busts restore the score from the start of the visit. A match can require a double to win, or allow any finish.
- Best-of matches continue until one player reaches the winning number of games.
- League table of overall games won and matches won, including wins by best-of length.
- Each player's highest 3-dart score is kept. When a player beats their record, the app shouts it out and shows a popup.
- A saved player roster. Add players once, then tick who is playing each match. Sitting a player out keeps their league scores.
- Manual dart entry, visit totals, and a remaining-score adjustment field.
- Undo, early end of turn, and the next game after a checkout.

## Run

1. Open `DartsScore.xcodeproj` in Xcode.
2. Choose an iPhone or iPad simulator.
3. Run the `DartsScore` scheme.

From the command line:

```bash
xcodegen generate
xcodebuild -scheme DartsScore -destination 'platform=iOS Simulator,name=iPhone 17' -configuration Debug build
```

## Scoring

The board uses standard segment order, clockwise from the top: 20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5.

A visit is up to three darts. After the third dart, a bust, or a checkout, the visit total is applied to the remaining score. If the score would go below zero, leave 1 with double-to-win, or reach zero without the required finish, the visit is a bust and the remaining score stays where it was.

A best-of-3 match is won by the first player to win 2 games. A best-of-5 match is won by the first player to win 3 games. The league table keeps every completed match, each player's total games won, and each player's matches won.
