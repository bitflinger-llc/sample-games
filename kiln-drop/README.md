# Kiln Drop

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A falling-block puzzle: turn and drop clay shapes to fill rows. Thirty workshop puzzles, five firings against the clock, and endless play.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Kiln Drop* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| Games built on it | [Gem Kiln](../gem-kiln) |

## What you can change when you extend it

Kiln Drop, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.well.size`.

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
| [`goals.gd`](goals.gd) | Reads one job of the `tour` rule: sets a kiln up for it, says what it asks for in words, and knows when it is done. |
| [`kiln.gd`](kiln.gd) | The rules of the kiln, with nothing to draw: the grid, the falling piece, what is next and held, and what clears. |
| [`layer.gd`](layer.gd) | Kiln Drop: a falling-block puzzle root. |
| [`paint.gd`](paint.gd) | How the kiln looks: bricks, the arch, clay tiles, gems and the marks on them. |
| [`sounds.gd`](sounds.gd) | A few short sounds, made from numbers when the game starts. |
| [`tour.gd`](tour.gd) | The jobs of Kiln Drop's workshop: five kilns, each with six puzzles and one firing against the clock. |
| [`well.gd`](well.gd) | The game on screen: its pages, the well, the buttons and every way to play it. |

## Making your own game from it

You don't change Kiln Drop. You build a new game on top of it, which is yours.

1. In the app, open Kiln Drop and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Kiln Drop and puts
   it in the catalogue.

To read Kiln Drop exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/kiln-drop.git
```

## Who can change what

- **Kiln Drop:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Kiln Drop can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
