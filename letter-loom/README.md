# Letter Loom

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A word game: spell words from seven letters and weave each one into a cloth, over 32 racks of hunts, clues, chains and ladders.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Letter Loom* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Letter Loom, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Letter Loom sets:

| Rule | Type | What it does |
|---|---|---|
| `puzzles` | Array | Your own racks, each as {letters, words}: up to seven letters and the words that count, in lower case. `bonus` may list more words that score but that no goal asks for. They take the journey's place, as a word hunt each, and the quick round's. Left alone, it holds the quick round's three classic racks. |
| `round.seconds` | float, 10 to 600 | How long a quick round lasts. Nothing else has a clock. |
| `word.shortest` | int, 2 to 7 | The fewest letters a word may have. More than 3 turns the journey into plain word hunts, since its goals need 3-letter words. |
| `hints.wait` | float, 5 to 600 | Seconds without a find before a free hint is ready. |
| `colours` | Dictionary | Hex colours for `back`, `tile`, `accent` and `found`. |

Events Letter Loom sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The title is on screen. | `loom` (Control) |
| `word.found` | A word was spelled for the first time in this round, everyday or bonus. | `word` (String), `score` (int) |
| `word.refused` | A word was not in the list, too short, already found, or didn't fit the chain. | `word` (String) |
| `round.over` | A quick round ended, or a rack was finished. | `found` (int), `of` (int), `score` (int) |
| `rack.done` | A journey or daily rack was finished. `rack` is its id: its letters in lower case, or daily. | `rack` (String), `stars` (int), `score` (int) |
| `hint.used` | A hint gave a letter away. `left` is how many are on the spool. | `left` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`board.gd`](board.gd) | What there is to do and what has been found: the goal, the stars, and every word as a chip. |
| [`cloth.gd`](cloth.gd) | One rack's band of a chapter's cloth. |
| [`cloth.gdshader`](cloth.gdshader) | One band of woven cloth. |
| [`layer.gd`](layer.gd) | Letter Loom: a word game root. |
| [`library.gd`](library.gd) | Which racks there are to play: the journey, the day's rack, the quick round's, and the ones a child brings in the `puzzles` rule. |
| [`loom.gd`](loom.gd) | Letter Loom: the screens, and the round being played. |
| [`marks.gd`](marks.gd) | Small drawn signs: star, hollow star, tick, lock, dot, ring. |
| [`page.gd`](page.gd) | One screen. |
| [`play.gd`](play.gd) | A rack on the loom: cloth on top, the goal and the words, then the tiles. |
| [`racks.gd`](racks.gd) | The journey: six chapters, 32 racks. |
| [`ring.gd`](ring.gd) | The word being spelled, the seven tiles and the keys around them. |
| [`sounds.gd`](sounds.gd) | Short sounds made from numbers, as docs/guide/ways-to-extend/ make-a-sound-from-numbers.md shows. |
| [`store.gd`](store.gd) | What Letter Loom keeps, in one save part. |
| [`weave.gd`](weave.gd) | One rack being played: which words count, what they do for the goal, and what a hint gives. |
| [`words-licence.txt`](words-licence.txt) |  |
| [`words.gd`](words.gd) | Made by tools/letter_loom_words.py from SCOWL (words-licence.txt). |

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
