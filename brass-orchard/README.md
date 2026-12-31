# Brass Orchard

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Classic three-ball pinball and a 23-stage orchard circuit with aimed serves, bumper combos, gate targets and a tournament cup.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Brass Orchard* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Change the look, keep the game](https://docs.godot.bitflinger.net/guide/ways-to-extend/change-the-look.html) |
| Games built on it | [Brass Orchard Night Garden](../brass-orchard-night-garden) |

## What you can change when you extend it

Brass Orchard, the root of this game, opens `rules.*`, `slots.skin`.
A game built on this one can change those, except what's sealed.

Rules Brass Orchard sets:

| Rule | Type | What it does |
|---|---|---|
| `table.theme` | String | Presentation theme. orchard or night (does not change game physics). |
| `balls` | int, 1 to 9 | Balls in a game. |
| `table.tilt` | float, 200 to 2500 | How hard the table pulls the ball down, in units a second squared. The table is 420 by 720. |
| `flipper.speed` | float, 5 to 40 | How fast a flipper swings, in radians a second. |
| `bumpers` | Array | Each bumper as `[x, y, radius]`. |
| `bumper.kick` | float | The speed a bumper throws the ball away at. |
| `bumper.points` | int | Points for each bumper hit. |
| `lights` | Array | Each lane light as `[x, y]`. Rolling over one lights it. |
| `lights.bonus` | int | Points when every light is lit. They then go out. |
| `colours` | Dictionary | Hex colours for `back`, `table`, `rail`, `ball`, `flipper`, `bumper`, `lit` and `ink`. |

Events Brass Orchard sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The table is ready. | `table` (Control) |
| `bumper.hit` | The ball struck a bumper. | `points` (int) |
| `lights.completed` | Every lane light was lit. | `points` (int) |
| `ball.drained` | A ball was lost between the flippers. | `left` (int) |
| `game.ended` | The last ball drained. | `points` (int) |

Slots:

| Name | What it is |
|---|---|
| `skin` | The table's art: a Node2D drawn on the 420 by 720 playfield (art may extend to 760), under the rails, bumpers, flippers and ball. Empty, the table is a plain shape. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`circuit.gd`](circuit.gd) | Each stage teaches a different target or table skill. |
| [`layer.gd`](layer.gd) | Brass Orchard: a pinball root. |
| [`table.gd`](table.gd) | Table-space physics and responsive screen-space HUD are kept separate. |

## Making your own game from it

You don't change Brass Orchard. You build a new game on top of it, which is yours.

1. In the app, open Brass Orchard and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Brass Orchard and puts
   it in the catalogue.

To read Brass Orchard exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/brass-orchard.git
```

## Who can change what

- **Brass Orchard:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Brass Orchard can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
