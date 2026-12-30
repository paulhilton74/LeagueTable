# Darts Score

An iPhone and iPad app for keeping darts scores the way a match is actually played: choose the game, read the instructions, tap the board where each dart landed, and let the app keep the score.

## Features

- Home screen for adding names, choosing who plays, removing a name, and picking a game. Each game shows numbered instructions before the match starts. The app opens on this menu, and a match in progress can be continued.
- The scoreboard puts two players side by side. Extra players sit on the next row. The player whose turn it is has a border, and each card shows Games Won and Best Score. Tap a player to amend their score.
- Home returns to the menu. Reset starts the same match again. End turn finishes the current visit.
- Games: 501, Around the Clock, Cricket, Shanghai, and Count Up. 501 can start at 301, 501, or 701, with double-to-win or straight out.
- Visual dartboard. Tap a bed to score singles, doubles, triples, the outer bull, the bullseye, or a miss. Pinch, or use the zoom buttons, to enlarge the board and drag to the doubles and trebles.
- Camera scoring. Face the phone toward a real board, mark the bull, the outer double, and the 20, then score each dart from the picture. Confirm the detected score, or change it if the dart was misread. A sample board is available when no camera is present.
- Each visit shows the three darts, the visit total, and the remaining score after subtraction.
- Busts restore the score from the start of the visit. A match can require a double to win, or allow any finish.
- Best-of matches continue until one player reaches the winning number of games.
- League table of overall games won and matches won, including wins by best-of length.
- A dart heatmap for each player shows every dart they have thrown since joining, for all games or for one game. Each bed on the board shows how many darts landed there, such as 17 in single 20 or 3 in double 20.
- Practice lets one player throw the selected game on their own. After each visit the same player throws again. A finished practice game stays off the league table, and those darts still count on the heatmap.
- Each player's highest 3-dart score is kept. When a player beats their record, the app shouts it out and shows a popup.
- A saved player roster. Add players once, then tick who is playing each match. Sitting a player out keeps their league scores.
- Manual entry on a number keypad. Tap a number to score a single, or tap Double or Triple first. Each tap moves on to the next dart and goes back to Single. In 501, Bust drops the darts from that visit and moves to the next player. Visit totals and a remaining-score adjustment field are there too.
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

## TestFlight with Xcode Cloud

The project has a shared `DartsScore` scheme, which Xcode Cloud needs to build the app, and is set up for automatic signing with bundle identifier `com.leaguetable.DartsScore`. Create an Xcode Cloud workflow from Xcode with **Integrate > Create Workflow**. Choose an Archive action for iOS and add a TestFlight internal testing post-action.

## Scoring

The board uses standard segment order, clockwise from the top: 20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5.

A visit is up to three darts. After the third dart, a bust, or a checkout, the visit total is applied to the remaining score. If the score would go below zero, leave 1 with double-to-win, or reach zero without the required finish, the visit is a bust and the remaining score stays where it was.

A best-of-3 match is won by the first player to win 2 games. A best-of-5 match is won by the first player to win 3 games. The league table keeps every completed match, each player's total games won, and each player's matches won.

Around the Clock moves on only when the current number is hit, then finishes on the bull. Cricket closes 20 to 15 and the bull with 3 marks, then scores while an opponent is still open. Shanghai scores only the round number from 1 to 20, and a single, double, and triple in one visit wins at once. Count Up adds every dart for 8 rounds. Tied round games play another round.
