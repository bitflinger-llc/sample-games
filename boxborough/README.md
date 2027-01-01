# Boxborough

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A tiny town to grow, over six chapters: homes need farms, shops need people, and what stands beside what matters.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Boxborough* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 2.0.0, the version in the catalogue |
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
| `town.wage` | float | Coins a second from each person in work, before the mood counts. |
| `town.tax` | float | Coins a second from each person. |
| `town.food_price` | float | Coins a second for each spare food a market sells. |
| `town.care` | float | Coins a second it costs to look after each building past the first `town.care_after`. |
| `town.care_after` | int | How many buildings look after themselves. |
| `town.rise` | float | How much dearer each building of a kind makes the next, as a share of its cost. |
| `town.rise_after` | int | How many of a kind can stand before the next one costs more. |
| `town.refund` | float, 0 to 1 | The share of a building's cost that clearing it gives back. |
| `town.felling` | int | Coins it costs to clear a tile of trees. |
| `town.help` | float | A town earning under one coin a second is given one a second until it has this many. |
| `chapters` | Array | The chapters, in order, each a Dictionary: `id`, `name`, `about`, `hour`, `coins`, `people`, `land`, `seed`, `season`, `steps`, `requests` and `gold`. Empty for a game that is only the free town. |
| `build.*` | Dictionary | One rule for each kind of building, such as `build.home`: its `label`, `cost`, and what it gives: `homes`, `food`, `jobs`, `joy`, `coins` or `sells`. `beside` changes those for each neighbour of a kind, `needs` names something it must touch, `grows` says what it can become, and `chapter` holds it back until then. Add `build.<id>` and an item named `<id>` to add a kind of building. |

Events Boxborough sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The board is on screen. | `world` (Node3D) |
| `town.built` | Something was built. | `id` (String), `tile` (Vector2i) |
| `town.cleared` | A building, or a tile of trees, was cleared. | `id` (String), `tile` (Vector2i) |
| `town.grown` | A building grew into a bigger one. `id` is what it is now. | `id` (String), `tile` (Vector2i) |
| `chapter.began` | A chapter, or the free town, is on screen. `again` is true when it was brought back as the player left it. | `id` (String), `again` (bool) |
| `chapter.ended` | A chapter's last task was done. | `id` (String), `people` (int) |

Items:

| Name | What it is |
|---|---|
| `*` | Every item is a kind of building: a function that returns a Node3D one tile wide, standing at its origin. Boxborough has `home`, `farm`, `shop`, `park`, `storehouse`, `workshop`, `market`, `fountain`, `bandstand`, `fishery`, `lantern`, `rowhouse`, `glasshouse` and `emporium`. |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`board.gd`](board.gd) | The board on screen: ground, buildings, paths, townsfolk and the camera. |
| [`buildings.gd`](buildings.gd) | How each building looks: functions that return a Node3D one tile wide, standing at y = 0. |
| [`chapters.gd`](chapters.gd) | The story of the borough, as data: the `chapters` rule. |
| [`hud.gd`](hud.gd) | Everything flat on the screen: the numbers, the task, the buttons, the message line and the cards. |
| [`layer.gd`](layer.gd) | Boxborough: a 3D root that is a town simulation, seen from a fixed tilted camera with no perspective. |
| [`town.gd`](town.gd) | One town, with nothing drawn: what stands where, what it all adds up to, and what happens each second. |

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
