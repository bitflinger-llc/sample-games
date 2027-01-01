# Stitchgrid

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A logic puzzle: the numbers on each row and column say which squares to stitch, and a named picture comes out.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Stitchgrid* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.1, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Check a child's work and say what's wrong](https://docs.godot.bitflinger.net/guide/ways-to-extend/check-a-childs-work.html) |
| Games built on it | [Stitchgrid Critters](../stitchgrid-critters) |

## What you can change when you extend it

Stitchgrid, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Stitchgrid sets:

| Rule | Type | What it does |
|---|---|---|
| `pictures` | Array | Each picture as `{"name", "collection", "rows"}` (or just its rows of text), `#` for a stitched square. The clues are worked out from the rows. A picture line logic can't finish alone is played as freeform. |
| `colours` | Dictionary | Hex colours for `back`, `cloth`, `stitch`, `cross`, `ink` and `done`. |
| `menu.first` | String | A collection to list first and name in the title, or "". |

Events Stitchgrid sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first grid is on screen. | `grid` (Control) |
| `square.changed` | A square was stitched, crossed or cleared. | `square` (Vector2i), `state` (int) |
| `picture.refused` | A picture was left out because something in it was wrong. It is also shown on screen. | `picture` (int), `problem` (String) |
| `picture.solved` | Every row and column matches its clue. | `picture` (int), `seconds` (float), `name` (String), `collection` (String) |
| `collection.finished` | Every picture in a collection is stitched. | `collection` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`grid.gd`](grid.gd) | Stitchgrid's screens: the menu, a collection's pictures, the board, the finished picture and the gallery. |
| [`layer.gd`](layer.gd) | Stitchgrid: a logic puzzle root. |
| [`pictures.gd`](pictures.gd) | Stitchgrid's pictures: four collections, small to large. |
| [`solver.gd`](solver.gd) | Line logic: what one row or column's clue says about its squares, given what is already known. |

## Making your own game from it

You don't change Stitchgrid. You build a new game on top of it, which is yours.

1. In the app, open Stitchgrid and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Stitchgrid and puts
   it in the catalogue.

To read Stitchgrid exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/stitchgrid.git
```

## Who can change what

- **Stitchgrid:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Stitchgrid can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
