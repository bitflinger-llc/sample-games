# Slabwise Sparks

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Slabwise with a squash on every landing, and a bounce and a burst of sparks for a perfect one.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Slabwise Sparks* |
| Built on | [Slabwise](../slabwise) |
| What it adds | a bounce, sparks |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Bring Godot's own nodes: tweens and particles](https://docs.godot.bitflinger.net/guide/ways-to-extend/tweens-and-particles.html) |

## What you can change when you extend it

Slabwise, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Slabwise Sparks sets:

| Rule | Type | What it does |
|---|---|---|
| `spring.landing` | float, 1 to 2 | How high a slab springs back after landing. 1 is no spring. |
| `spring.perfect` | float, 1 to 2 | How high it springs after a perfect landing. |
| `sparks.count` | int, 1 to 400 | Sparks from a perfect landing. |
| `sparks.colour` | String | The sparks' hex colour. |

From [Slabwise](../slabwise):

Rules Slabwise sets:

| Rule | Type | What it does |
|---|---|---|
| `slab.size` | Array | Width, height and depth of the first slab, in metres. |
| `slab.speed` | float, 1 to 30 | How fast a slab slides at the start, in metres a second. |
| `slab.quicken` | float, 0 to 2 | Speed added after every slab placed. |
| `slab.snap` | float, 0 to 1 | A miss smaller than this many metres counts as perfect and trims nothing. |
| `colours` | Array | Hex colours the slabs cycle through, bottom to top. |

Events Slabwise sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The base is down and the first slab is sliding. | `world` (Node3D) |
| `slab.placed` | A slab was stopped over the tower. `perfect` is true when it landed right on the one below. `slab` is the slab itself, now part of the tower, and `world` is the 3D world it sits in. | `height` (int), `perfect` (bool), `slab` (MeshInstance3D), `world` (Node3D) |
| `tower.done` | A slab missed the tower entirely. | `height` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Slabwise Sparks: every slab lands with a little squash, and a perfect one bounces and throws out a burst of sparks. |

## Making your own game from it

You don't change Slabwise Sparks. You build a new game on top of it, which is yours.

1. In the app, open Slabwise Sparks and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Slabwise Sparks and puts
   it in the catalogue.

To read Slabwise Sparks exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/slabwise-sparks.git
```

## Who can change what

- **Slabwise Sparks:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Slabwise Sparks can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
