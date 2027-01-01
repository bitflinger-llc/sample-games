# Slabwise

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Build a town one tap at a time: stop each sliding slab, keep what overlaps, and see every tower stand as you built it.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Slabwise* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Bring Godot's own nodes: tweens and particles](https://docs.godot.bitflinger.net/guide/ways-to-extend/tweens-and-particles.html) |
| Games built on it | [Slabwise Sparks](../slabwise-sparks) |

## What you can change when you extend it

Slabwise, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Slabwise sets:

| Rule | Type | What it does |
|---|---|---|
| `slab.size` | Array | Width, height and depth of the first slab, in metres. The towers of the town grow or shrink with it. |
| `slab.speed` | float, 1 to 30 | How fast a slab slides at the start of the Classic tower, in metres a second. The town's towers go faster or slower with it. |
| `slab.quicken` | float, 0 to 2 | Speed added after every slab placed in the Classic tower. |
| `slab.snap` | float, 0 to 1 | In the Classic tower, a miss smaller than this many metres counts as perfect and trims nothing. The town's perfect mark, which is a time and not a distance, widens or narrows with it. |
| `colours` | Array | Hex colours the slabs cycle through, bottom to top. |
| `town` | Dictionary | The towers to build: `id` (its save part), `game`, `title`, `start`, `place`, `streets` (`name`, `towers`), `ending`, `towers`, and optionally `show`, a script with `begin()`, `step(delta)` and `look()` played from the title. A tower has `id`, `name`, `order`, `tip`, `base`, `storeys`, `stars`, and may have `lives`, `hands`, `twists`, `piers`, `balance` with `limit`. A storey has `n`, `speed`, `say`, and may have `travel`, `quicken`, `jitter`, `from` (any or turns), `axis`, `motion` (steady, linger, hesitate, dash, swing, feint), `motion_any`, `kinds` (stone, ice, glass, lintel), `steps`, `planks`, `arch`, `bells`, `wind`, `pair`, `beats`, `dark`, `blink`, `offer` with `offers`, `marks`, and `need` (rows, perfects or wide). |
| `offers` | Dictionary | Slabs to choose between, by name: `name`, `sub`, and what they change: `grow`, `pace`, `kind`, `mass`, `tint`, `gift`. |
| `twists` | Dictionary | What makes one tower unlike another, by name: each a script that extends `res://layers/slabwise/twist.gd`. |
| `look.calm` | bool | True while the player asks for less motion. Slabwise sets it; read it, and throw fewer sparks. |

Events Slabwise sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The world is there, behind the first screen. | `world` (Node3D) |
| `slab.placed` | A slab was stopped over the tower. `perfect` is true when it landed right on the one below. `slab` is the slab itself, now part of the tower, and `world` is the 3D world it sits in. | `height` (int), `perfect` (bool), `slab` (MeshInstance3D), `world` (Node3D) |
| `slab.lost` | A slab fell. `how` is missed, thin, cracked, pegs, tipped or gone. | `height` (int), `how` (String) |
| `tower.done` | A tower ended, finished or not. | `height` (int) |
| `tower.ended` | The same moment, with which tower it was, whether it was finished, and its stars. | `tower` (String), `won` (bool), `height` (int), `stars` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`edge.gdshader`](edge.gdshader) | Drawn over every slab: a lit edge as wide on the screen whatever the slab's size, and a soft shade towards its foot, where it meets the one below. |
| [`hud.gd`](hud.gd) | The words and gauges over the tower. |
| [`keep.gd`](keep.gd) | What is kept between sittings: the towers built, exactly as they were built, their stars, the best endless heights and the settings. |
| [`layer.gd`](layer.gd) | Slabwise: a whole game from one input. |
| [`mark.gdshader`](mark.gdshader) | A flat outline on the tower: where the next slab should land. |
| [`pages.gd`](pages.gd) | The words and buttons of every screen, as blocks for ui.gd to lay out. |
| [`site.gd`](site.gd) | One tower being built: what slides, where it lands and what is left of it. |
| [`sounds.gd`](sounds.gd) | Every sound in Slabwise, worked out from numbers: see the guide page on making a sound from numbers. |
| [`towers.gd`](towers.gd) | Slabwise Town, as data: sixteen towers in five streets. |
| [`twist.gd`](twist.gd) | Something that makes one tower unlike another. |
| [`ui.gd`](ui.gd) | Words, buttons and little pictures laid out for any screen, and the rules for pressing them. |
| [`view.gd`](view.gd) | What the tower and the town look like. |
| [`yard.gd`](yard.gd) | The game around the tower: which screen is up, what a press does, and what a tower leaves behind. |

## Making your own game from it

You don't change Slabwise. You build a new game on top of it, which is yours.

1. In the app, open Slabwise and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Slabwise and puts
   it in the catalogue.

To read Slabwise exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/slabwise.git
```

## Who can change what

- **Slabwise:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Slabwise can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
