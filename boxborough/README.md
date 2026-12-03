# Boxborough

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A tiny town to grow: homes need farms, shops need people, parks keep everyone cheerful.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Boxborough* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.1.0, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Boxborough, the root of this game, opens `rules.*`, `items`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.board.*`.

Rules Boxborough sets:

| Rule | Type | What it does |
|---|---|---|
| `board.tiles` | int | Tiles along each side of the board. Sealed. |
| `town.coins` | float | Coins the town starts with. |
| `town.seed` | Array | What is already built when the game starts, each as `[id, x, y]`. |
| `build.*` | Dictionary | One rule for each kind of building, such as `build.home`: its `label`, `cost`, and what it gives: `homes`, `food`, `jobs` or `joy`. Add `build.<id>` and an item named `<id>` to add a kind of building. |

Events Boxborough sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The board is on screen. | `world` (Node3D) |
| `town.built` | Something was built. | `id` (String), `tile` (Vector2i) |

Items:

| Name | What it is |
|---|---|
| `*` | Every item is a kind of building: a function that returns a Node3D one tile wide, standing at its origin. Boxborough has `home`, `farm`, `shop` and `park`. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`layer.gd`](layer.gd) | Boxborough: a 3D root that is a town simulation, seen from a fixed tilted camera with no perspective. |

## Making your own game from it

You don't change Boxborough. You build a new game on top of it, which is yours.

1. In the app, open Boxborough and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Boxborough and puts
   it in the catalogue.

To read Boxborough exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/boxborough.git
```

## Who can change what

- **Boxborough:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Boxborough can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
