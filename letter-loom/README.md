# Letter Loom

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A word game: spell as many words as you can from seven letters before the clock runs out.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Letter Loom* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Letter Loom, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Letter Loom sets:

| Rule | Type | What it does |
|---|---|---|
| `puzzles` | Array | The rounds, each as {letters, words}: the letters on the tiles and every word that counts, in lower case. |
| `round.seconds` | float, 10 to 600 | How long a round lasts. |
| `word.shortest` | int, 2 to 7 | The fewest letters a word may have. |
| `colours` | Dictionary | Hex colours for `back`, `tile`, `accent` and `found`. |

Events Letter Loom sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first round is on screen. | `loom` (Control) |
| `word.found` | A word on the list was spelled for the first time. | `word` (String), `score` (int) |
| `word.refused` | A word was not on the list, too short, or already found. | `word` (String) |
| `round.over` | The clock ran out or every word was found. | `found` (int), `of` (int), `score` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Letter Loom: a word game root. |
| [`loom.gd`](loom.gd) | One round of Letter Loom. |

## Making your own game from it

You don't change Letter Loom. You build a new game on top of it, which is yours.

1. In the app, open Letter Loom and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Letter Loom and puts
   it in the catalogue.

To read Letter Loom exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/letter-loom.git
```

## Who can change what

- **Letter Loom:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Letter Loom can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
