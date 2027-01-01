# Gem Kiln

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Kiln Drop turned into a colour-matching game: drop gems in twos and threes, join four of a colour and set off chains.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Gem Kiln* |
| Built on | [Kiln Drop](../kiln-drop) |
| What it adds | gems in twos and threes, matching by colour, chains, a workshop of 35 jobs with ringed gems and slag |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Kiln Drop, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.well.size`.

From [Kiln Drop](../kiln-drop):

Rules Kiln Drop sets:

| Rule | Type | What it does |
|---|---|---|
| `well.size` | Array | Columns and rows of the well. |
| `shapes` | Array | The shapes that fall, each a list of [x, y] cells around [0, 0]. |
| `colours` | Array | Hex colours a cell can have. |
| `colour.per_cell` | bool | True gives every cell of a shape its own colour; false colours a shape by its place in `shapes`. |
| `clear.mode` | String | `rows` clears full rows. `groups` clears touching cells of one colour and lets the rest fall. |
| `clear.group` | int, 2 to 12 | How many touching cells of one colour clear in `groups` mode. |
| `fall.interval` | float, 0.05 to 3 | Seconds between one-row falls at the start. |
| `fall.quicken` | float, 0.5 to 1 | In endless play, the interval is multiplied by this after every clear. |
| `hold` | bool | True lets the player put a piece aside in endless play. A job says so for itself. |
| `look` | String | `clay` for tiles in a brick kiln, `gems` for cut jewels. |
| `title` | String | The name on the first page. |
| `title.line` | String | The line under the name. |
| `help` | Array | What How to play says, a paragraph each. |
| `tour` | Array | The workshop: kilns, each {name, about, jobs}. A job has an id, a name, a goal (`rows`, `cells`, `at_once`, `chain`, `marked`, `slag`, `empty` or `fit`), and either a map, pieces and an answer, or `live` for a firing against the clock. See tour.gd. |

Events Kiln Drop sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The well is on screen. | `well` (Control) |
| `shape.locked` | A shape came to rest. | `cells` (int) |
| `cells.cleared` | Cells were cleared. | `count` (int), `score` (int), `rows` (int), `chain` (int) |
| `game.over` | The kiln is full, in endless play or a firing. | `score` (int) |
| `job.started` | A workshop job began. | `id` (String) |
| `job.done` | A workshop job was finished. | `id` (String), `star` (bool) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Gem Kiln: a different puzzle from the same well, made only by changing rules. |
| [`tour.gd`](tour.gd) | The jobs of Gem Kiln's workshop, played by Kiln Drop's own code: five kilns, each with six puzzles and one firing against the clock. |

## Making your own game from it

You don't change Gem Kiln. You build a new game on top of it, which is yours.

1. In the app, open Gem Kiln and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Gem Kiln and puts
   it in the catalogue.

To read Gem Kiln exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/gem-kiln.git
```

## Who can change what

- **Gem Kiln:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Gem Kiln can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
