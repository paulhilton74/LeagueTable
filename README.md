# Darts Score

An iPhone and iPad app for keeping darts scores the way a match is actually played: tap the board where each dart landed, watch the visit add up, then see that total come off the player's remaining score.

## Features

- Visual dartboard. Tap a bed to score singles, doubles, triples, the outer bull, the bullseye, or a miss.
- Standard 501 scoring, with 301 and 701 available in Settings.
- Each visit shows the three darts, the visit total, and the remaining score after subtraction.
- Busts restore the score from the start of the visit. Double-out is on by default.
- Add, rename, and remove players.
- Manual dart entry, visit totals, and a remaining-score adjustment field.
- Undo, early end of turn, and a new leg after a checkout.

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

A visit is up to three darts. After the third dart, a bust, or a checkout, the visit total is applied to the remaining score. If the score would go below zero, leave 1 with double-out, or reach zero without a double, the visit is a bust and the remaining score stays where it was.
