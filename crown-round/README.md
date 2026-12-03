# Crown Round

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A party board game for two to four players on one phone: spin, move, and win stars in quick minigames.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Crown Round* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| Games built on it | [Crown Round: Steady Hands](../crown-extras) |

## What you can change when you extend it

Crown Round, the root of this game, opens `rules.*`, `items`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.players.most`.

Rules Crown Round sets:

| Rule | Type | What it does |
|---|---|---|
| `players.count` | int, 2 to 4 | How many players pass the phone around. |
| `players.most` | int | The most players the board has room for. |
| `players.colours` | Array | A hex colour for each player. |
| `rounds.count` | int, 1 to 20 | How many rounds are played before the crown is given. |
| `board.spaces` | Array | The ring of spaces, each `gain`, `lose`, `plain` or `swap`. |
| `stars.gain` | int | Stars for landing on a `gain` space. |
| `stars.lose` | int | Stars lost on a `lose` space. |
| `stars.minigame` | int | Stars for winning a minigame. |
| `spin.most` | int, 2 to 12 | The highest number a spin can give. |

Events Crown Round sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The board is on screen. | `board` (Control) |
| `turn.taken` | A player spun and moved. | `player` (int), `spin` (int), `space` (String) |
| `minigame.won` | A minigame finished. | `minigame` (String), `player` (int) |
| `game.over` | The last round ended. | `winner` (int), `stars` (int) |

Items:

| Name | What it is |
|---|---|
| `*` | Every item is a minigame: a function that returns a new node extending `minigame.gd`. Register one and it joins the rotation. |

Scripts a game built on it can load:

| Name | What it is |
|---|---|
| `minigame.gd` | The base every minigame extends. Set `title` and `how`, draw and take input, and call `finish(score)` when the player's go is over. The highest score wins. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`board.gd`](board.gd) | The board, the turn order and the minigame rounds. |
| [`flurry.gd`](flurry.gd) | Tap as many times as you can before the bar runs out. |
| [`layer.gd`](layer.gd) | Crown Round: a party board game played by passing one phone around. |
| [`minigame.gd`](minigame.gd) | The base every minigame extends. |
| [`needle.gd`](needle.gd) | Stop the needle as close to the mark as you can. |

## Making your own game from it

You don't change Crown Round. You build a new game on top of it, which is yours.

1. In the app, open Crown Round and tap **Extend this**. That makes your own
   game, built on this one. The app's editor is enough to change rules and
   add code, and **Save** keeps a new version.
2. To work on a computer instead, the **New variation** screen shows your
   game's address under **Or work on a computer**. Clone it, change it, then
   commit and push:

   ```sh
   git clone https://prod.godot.bitflinger.net/git/<you>/<your-game>.git
   cd <your-game>
   # change layer.gd, add files
   git commit -am "Say what you changed"
   git push
   git pull   # gets anything you saved from the app since
   ```

   A push saves a new version. Nobody plays it until you publish. Signing
   in to push uses your Bitflinger Games account.
3. **Publish** in the app builds your latest version over Crown Round and puts
   it in the catalogue.

To read Crown Round exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/crown-round.git
```

## Who can change what

- **Crown Round:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Crown Round can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
