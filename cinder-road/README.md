# Cinder Road

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

An amber RPG through Hearthwick, branching wood and marsh paths, working ruins and a two-phase Wyrm.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Cinder Road* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.2, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Cinder Road, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.screen.*`.

Rules Cinder Road sets:

| Rule | Type | What it does |
|---|---|---|
| `screen.size` | Vector2i | The size of the pixel screen. Sealed. |
| `palette` | Array | The four hex colours everything is drawn in, darkest first. |
| `map.rows` | Array | The map, one row of text each. `T` is a tree, `~` water, `.` path, `,` grass where monsters wait, `=` road, `@` where you start, `H` your house, `N` someone to talk to, `P` a flask, `C` the boss's cave. The default trailhead is the first campaign map; a classic map without campaign markers remains a single-map variation. |
| `hero.hp` | int | The hero's health. |
| `hero.spirit` | int | The hero's spirit, spent on spells. |
| `hero.attack` | int | How hard the hero hits. |
| `encounters.grass` | Array | The enemies that can jump out of the grass, by id. |
| `encounters.chance` | float, 0 to 1 | The chance of a fight on each step in grass. |
| `encounters.boss` | String | The enemy waiting in the cave, by id. |
| `enemy.*` | Dictionary | One rule for each enemy, such as `enemy.mossling`: its `name`, `hp`, `attack`, `xp` and `shape` (`blob`, `bat` or `wyrm`). |
| `campaign.enabled` | bool | Enable the authored five-chapter journey. Disable for an independent single-map variation. |
| `campaign.areas` | Dictionary | Area definitions: name, chapter, rows, spawn, points and doors; points hold requirements, flags and rewards, and doors lead to named areas. |
| `campaign.puzzles` | Dictionary | Named landmark puzzles: ordered symbols, vector controls, weighted selections, clue-matching answers or crate-and-socket map puzzles; each has a flag, requirements and reward. |
| `campaign.objectives` | Array | Ordered [flag, hint] pairs giving the next quest hint. |

Events Cinder Road sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The game is on screen. | `game` (Node2D) |
| `quest.done` | The boss was beaten. | `quest` (String) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`campaign.gd`](campaign.gd) | Authored five-chapter journey: distinct rooms, branches and puzzle mechanics. |
| [`game.gd`](game.gd) | Cinder Road: a sealed 320x180 picture, with a data-driven five-chapter journey. |
| [`layer.gd`](layer.gd) | Data in rules is the extension seam; the pixel screen remains sealed. |
| [`pixel_font.gd`](pixel_font.gd) | Original hand-drawn 5x7 variable-width glyph strip. |

## Making your own game from it

You don't change Cinder Road. You build a new game on top of it, which is yours.

1. In the app, open Cinder Road and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Cinder Road and puts
   it in the catalogue.

To read Cinder Road exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/cinder-road.git
```

## Who can change what

- **Cinder Road:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Cinder Road can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
