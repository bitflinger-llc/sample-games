# Tumbledown Ramps

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Tumbledown with two more levels of long ramps after the first three.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Tumbledown Ramps* |
| Built on | [Tumbledown](../tumbledown) |
| What it adds | two levels |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Stack children that each add](https://docs.godot.bitflinger.net/guide/ways-to-extend/stack-children.html) |
| Games built on it | [Tumbledown Towers](../tumbledown-towers) |

## What you can change when you extend it

Tumbledown, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

From [Tumbledown](../tumbledown):

Rules Tumbledown sets:

| Rule | Type | What it does |
|---|---|---|
| `levels` | Array | Each level has `ball` and `cup` as `[x, y]` on a 1280 by 720 board, and `blocks` as `[x, y, wide, tall, turn, kind]`. Kind is `fixed`, `prop` (stays put until tapped away) or `loose` (falls and slides). |
| `marble.bounce` | float, 0 to 0.9 | How springy the marble is. |
| `marble.size` | float, 8 to 60 | The marble's radius. |
| `colours` | Dictionary | Hex colours for `back`, `fixed`, `prop`, `loose`, `marble`, `cup` and `ink`. |

Events Tumbledown sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first level is set. | `board` (Node2D) |
| `block.removed` | A block was tapped away. | `taps` (int) |
| `marble.lost` | The marble fell off the board and the level was reset. |  |
| `level.solved` | The marble settled in the cup. | `level` (int), `taps` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Tumbledown Ramps: two more levels after Tumbledown's three. |

## Making your own game from it

You don't change Tumbledown Ramps. You build a new game on top of it, which is yours.

1. In the app, open Tumbledown Ramps and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Tumbledown Ramps and puts
   it in the catalogue.

To read Tumbledown Ramps exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/tumbledown-ramps.git
```

## Who can change what

- **Tumbledown Ramps:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Tumbledown Ramps can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
