# Four Abreast Blocker

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Four in a row against Blocker, a bot that always blocks you first. Beat it seven ways, on seven racks.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Four Abreast Blocker* |
| Built on | [Four Abreast](../four-abreast) |
| What it adds | a new bot, and a league of seven rounds against it |
| Version here | 2.0.1, the version in the catalogue |
| Rating | All ages |
| What it teaches | [A slot that holds a behaviour](https://docs.godot.bitflinger.net/guide/ways-to-extend/a-slot-that-holds-a-behaviour.html) |

## What you can change when you extend it

Four Abreast, the root of this game, opens `rules.*`, `slots.bot`.
A game built on this one can change those, except what's sealed.

Rules Four Abreast Blocker sets:

| Rule | Type | What it does |
|---|---|---|
| `blocker.wins_first` | bool | In quick games. False: the bot blocks you before taking a win. True: it takes a win first. |
| `blocker.slips` | float, 0 to 1 | In quick games, how often it forgets to block, from 0 (never) to 1 (always). |

Slots:

| Name | What it is |
|---|---|
| `bot` | Filled: the blocker. Fill it again with your own function to play a different bot. |

From [Four Abreast](../four-abreast):

Rules Four Abreast sets:

| Rule | Type | What it does |
|---|---|---|
| `rack.size` | Array | Columns across and rows down, 3 to 12 each. Lessons, puzzles and opponents may say their own. |
| `line.length` | int, 3 to 6 | Counters in a row that win. |
| `bot.care` | float, 0 to 1 | How often the bot looks before it plays, in a normal quick game. 0 plays anywhere, 1 never misses a win or a block. An easy game halves it. |
| `bot.name` | String | What the quick game calls the bot. |
| `bot.about` | String | A sentence about the bot, said as a game with it begins. |
| `lessons` | Array | The lessons, each a Dictionary: `id`, `name`, `say`, `moves` (the columns played so far, as in "4433"; you play next) and either `wins_in` (win with this many counters) or `holds` (the other side must not be able to win with this many). `size`, `line` and `stones` change the rack. Empty for none. |
| `puzzles` | Array | Sets of puzzles, each a Dictionary: `name`, `about`, `hint`, `wins_in` or `holds`, and `moves`, a list of positions. `each` instead of `moves` is a list of Dictionaries, for puzzles that differ in `size`, `line` or `stones`. Empty for none. |
| `league` | Array | The opponents in order, each a Dictionary: `id`, `name`, `about`, `tip`, and either `style` (how the game's own bot plays it: see `mind.gd`) or `brain`, a function like the one in the `bot` slot. `size`, `line` and `stones` (how many at the foot of each column) change the rack, and `first` set to "bot" has the opponent begin every game. Empty for none. |
| `colours` | Dictionary | Hex colours for `back`, `rack`, `hole`, `you`, `bot` and `ink`. |

Events Four Abreast sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The rack is on screen. | `rack` (Control) |
| `counter.dropped` | A counter was dropped. In a game for two, `by_you` is true for player 1. | `by_you` (bool), `column` (int) |
| `game.ended` | Someone lined up, or the rack filled: `you`, `bot` or `draw`. Not sent for lessons and puzzles. | `result` (String) |
| `match.ended` | A league match was won or lost. `points` is games won by you and by them. | `id` (String), `won` (bool), `points` (Array) |
| `puzzle.solved` | A puzzle or a lesson was solved. `medal` is `gold` or `silver`. | `id` (String), `lesson` (bool), `medal` (String) |

Slots:

| Name | What it is |
|---|---|
| `bot` | A function that returns the bot's brain: another function, handed the board, that answers with the column to play. The board has `open` (the columns not full), `across`, `down`, `cells` (0 empty, 1 you, 2 the bot, 3 a stone, row by row from the top) and `would_win(column, side)`. Filled, quick games are against this bot, and the three strengths go. Empty, Four Abreast uses its own bot, as careful as `bot.care` says. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Four Abreast Blocker: a different bot. |
| [`rounds.gd`](rounds.gd) | Blocker's league: the same bot seven times, on a different rack or with a different habit. |

## Making your own game from it

You don't change Four Abreast Blocker. You build a new game on top of it, which is yours.

1. In the app, open Four Abreast Blocker and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Four Abreast Blocker and puts
   it in the catalogue.

To read Four Abreast Blocker exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/four-abreast-blocker.git
```

## Who can change what

- **Four Abreast Blocker:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Four Abreast Blocker can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
