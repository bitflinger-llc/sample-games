# Kiln Drop

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A falling-block puzzle: turn and drop clay shapes to fill rows before the kiln fills up.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Kiln Drop* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.1.0, the version in the catalogue |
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
| `fall.quicken` | float, 0.5 to 1 | The interval is multiplied by this after every clear. |

Events Kiln Drop sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The well is on screen. | `well` (Control) |
| `shape.locked` | A shape came to rest. | `cells` (int) |
| `cells.cleared` | Cells were cleared. | `count` (int), `score` (int) |
| `game.over` | A new shape had no room. | `score` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Kiln Drop: a falling-block puzzle root. |
| [`well.gd`](well.gd) | The well: the grid, the falling shape, clearing, scoring and the drawing. |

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
