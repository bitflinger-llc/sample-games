# Thornkeep

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A top-down action adventure: swing a blade, find keys, and fight through three rooms to the keep's treasure.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Thornkeep* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Add a letter to a map's legend](https://docs.godot.bitflinger.net/guide/ways-to-extend/add-to-the-legend.html) |
| Games built on it | [Thornkeep Spikes](../thornkeep-spikes) |

## What you can change when you extend it

Thornkeep, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Thornkeep sets:

| Rule | Type | What it does |
|---|---|---|
| `map.rows` | Array | The keep, one string a row. # wall, . floor, @ start, e creature, B brute, k key, D locked door, h heart, $ treasure. |
| `tiles` | Dictionary | Marks of your own for `map.rows`, each a one-letter key with `colour`, and any of `solid` (true blocks the way), `hurts` (hearts lost on stepping in) and `slows` (1 is full speed). |
| `hero.hearts` | int, 1 to 12 | Hearts the hero starts with. |
| `hero.speed` | float, 60 to 500 | How fast the hero walks, in pixels a second. |
| `blade.reach` | float, 30 to 160 | How far the blade reaches, in pixels. |
| `creature.hp` | int | Blows a creature takes. |
| `creature.speed` | float | How fast a creature chases, in pixels a second. |
| `brute.hp` | int | Blows the brute takes. |
| `colours` | Dictionary | Hex colours for `floor`, `wall`, `hero`, `blade`, `creature`, `brute`, `door` and `gold`. |

Events Thornkeep sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The keep is on screen. | `keep` (Control) |
| `blade.swung` | The hero swung the blade. |  |
| `creature.felled` | A creature or the brute was beaten. | `brute` (bool) |
| `hero.hurt` | The hero lost a heart. | `hearts` (int) |
| `door.opened` | A key was used on a door. |  |
| `treasure.found` | The hero reached the treasure. |  |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`keep.gd`](keep.gd) | The keep: the map, the hero, the creatures and the drawing. |
| [`layer.gd`](layer.gd) | Thornkeep: a real-time, top-down action adventure root. |

## Making your own game from it

You don't change Thornkeep. You build a new game on top of it, which is yours.

1. In the app, open Thornkeep and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Thornkeep and puts
   it in the catalogue.

To read Thornkeep exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/thornkeep.git
```

## Who can change what

- **Thornkeep:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Thornkeep can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
