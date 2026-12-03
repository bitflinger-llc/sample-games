# Wickfall Shrines

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Wickfall with a guarded shrine on every second floor that mends you fully and sharpens your blade.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Wickfall Shrines* |
| Built on | [Wickfall](../wickfall) |
| What it adds | shrines, their guards |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [A root that sends events for its children](https://docs.godot.bitflinger.net/guide/ways-to-extend/events-for-children.html) |

## What you can change when you extend it

Wickfall, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Wickfall Shrines sets:

| Rule | Type | What it does |
|---|---|---|
| `shrine.every` | int, 1 to 20 | A shrine on every this many floors. |
| `shrine.guard` | String | The creature that guards each shrine, from Wickfall's `creatures` rule. Empty for none. |

From [Wickfall](../wickfall):

Rules Wickfall sets:

| Rule | Type | What it does |
|---|---|---|
| `floors` | int, 1 to 30 | Floors to the bottom. Reaching the last stair wins. |
| `floor.size` | Array | Squares across and down on every floor. |
| `floor.rooms` | int, 2 to 20 | Rooms the digger tries to fit on a floor. |
| `seed` | int | 0 digs a new cellar every run. Any other number digs the same one each time. |
| `hero` | Dictionary | The hero's `health`, `strike` and `sight` in squares. |
| `creatures` | Dictionary | Each creature by name: `health`, `strike`, the first `floor` it is found on, and a hex `colour`. |
| `finds` | Dictionary | Each find by name: what it `mends` or adds to `strike` or `health`, and a hex `colour`. `"scatter": false` keeps it off the floors unless a game built on this one places it. |
| `floor.creatures` | Array | Fewest and most creatures on the first floor. Each floor down adds one. |
| `floor.finds` | int | Finds on each floor. |
| `colours` | Dictionary | Hex colours for `dark`, `floor`, `wall`, `hero`, `stair` and `ink`. |

Events Wickfall sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The first floor is dug. | `cellar` (Control) |
| `run.started` | A new run began: the cellar is dug again and the hero starts over. | `hero` (Dictionary) |
| `floor.entered` | A floor was dug and the hero is on it. `free` is the empty squares, and `place_find` and `place_creature` put something on one: each takes a square and a name from `finds` or `creatures`, and answers true when it did. | `floor` (int), `floors` (int), `free` (Array), `place_find` (Callable), `place_creature` (Callable) |
| `creature.felled` | A creature was struck down. | `creature` (String) |
| `find.taken` | The hero picked something up. | `find` (String) |
| `run.ended` | The hero fell or reached the bottom. | `won` (bool), `floor` (int), `felled` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Wickfall Shrines: a shrine on every second floor that mends you fully and sharpens your blade, but a guard waits beside it. |

## Making your own game from it

You don't change Wickfall Shrines. You build a new game on top of it, which is yours.

1. In the app, open Wickfall Shrines and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Wickfall Shrines and puts
   it in the catalogue.

To read Wickfall Shrines exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/wickfall-shrines.git
```

## Who can change what

- **Wickfall Shrines:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Wickfall Shrines can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
