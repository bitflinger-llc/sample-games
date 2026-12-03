# Four Abreast Blocker

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Four in a row against a new bot that always blocks you first, and otherwise plays anywhere.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Four Abreast Blocker* |
| Built on | [Four Abreast](../four-abreast) |
| What it adds | a new bot |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [A slot that holds a behaviour](https://docs.godot.bitflinger.net/guide/ways-to-extend/a-slot-that-holds-a-behaviour.html) |

## What you can change when you extend it

Four Abreast, the root of this game, opens `rules.*`, `slots.bot`.
A game built on this one can change those, except what's sealed.

Rules Four Abreast Blocker sets:

| Rule | Type | What it does |
|---|---|---|
| `blocker.wins_first` | bool | False: the bot blocks you before taking a win. True: it takes a win first. |
| `blocker.slips` | float, 0 to 1 | How often it forgets to block, from 0 (never) to 1 (always). |

Slots:

| Name | What it is |
|---|---|
| `bot` | Filled: the blocker. Fill it again with your own function to play a different bot. |

From [Four Abreast](../four-abreast):

Rules Four Abreast sets:

| Rule | Type | What it does |
|---|---|---|
| `rack.size` | Array | Columns across and rows down. |
| `line.length` | int, 3 to 6 | Counters in a row that win. |
| `bot.care` | float, 0 to 1 | How often the bot looks ahead before it plays. 0 plays anywhere, 1 never misses a win or a block. |
| `colours` | Dictionary | Hex colours for `back`, `rack`, `hole`, `you`, `bot` and `ink`. |

Events Four Abreast sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The rack is empty. | `rack` (Control) |
| `counter.dropped` | A counter landed. | `by_you` (bool), `column` (int) |
| `game.ended` | Someone lined up, or the rack filled. | `result` (String) |

Slots:

| Name | What it is |
|---|---|
| `bot` | A function that returns the bot's brain: another function, handed the board, that answers with the column to play. The board has `open` (the columns not full), `across`, `down`, `cells` (0 empty, 1 you, 2 the bot, row by row from the top) and `would_win(column, side)`. Empty, Four Abreast uses its own bot, as careful as `bot.care` says. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Four Abreast Blocker: a different bot. |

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
