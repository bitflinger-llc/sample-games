# Reedmere Giants

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Reedmere's lake, with every fish bigger, slower and worth twice the points.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Reedmere Giants* |
| Built on | [Reedmere](../reedmere) |
| What it adds | bigger fish, a longer outing |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Build on the parent's numbers](https://docs.godot.bitflinger.net/guide/ways-to-extend/build-on-the-parents-numbers.html) |

## What you can change when you extend it

Reedmere, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

From [Reedmere](../reedmere):

Rules Reedmere sets:

| Rule | Type | What it does |
|---|---|---|
| `outing.seconds` | float, 20 to 600 | How long the outing lasts. |
| `fish` | Array | Each kind of fish: `name`, `colour`, `depth` as `[from, to]` in parts of the water from 0 to 1, `speed`, `length` in pixels, `points` and `count`. |
| `snags` | int, 0 to 20 | Old boots drifting about. One on the hook is worth nothing and reels in slowly. |
| `line.speed` | float, 0.1 to 3 | Parts of the water the hook travels a second. |
| `boat.speed` | float, 50 to 2000 | Pixels a second the boat rows. |
| `colours` | Dictionary | Hex colours for `sky`, `water`, `deep`, `boat`, `line`, `ink` and `snag`. |

Events Reedmere sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The boat is out. | `water` (Control) |
| `fish.hooked` | Something took the hook. | `kind` (String) |
| `fish.landed` | The hook came up with something on it. | `kind` (String), `points` (int), `total` (int) |
| `outing.ended` | The light went. | `points` (int), `landed` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Reedmere Giants: every fish is a fifth longer, a little slower and worth twice the points. |

## Making your own game from it

You don't change Reedmere Giants. You build a new game on top of it, which is yours.

1. In the app, open Reedmere Giants and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Reedmere Giants and puts
   it in the catalogue.

To read Reedmere Giants exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/reedmere-giants.git
```

## Who can change what

- **Reedmere Giants:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Reedmere Giants can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
