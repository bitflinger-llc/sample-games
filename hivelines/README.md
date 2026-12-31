# Hivelines

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Plan and grow a honeycomb colony across twelve themed gardens and 36 distinct trials, or play a classic match.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Hivelines* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.2.1, the version in the catalogue |
| Rating | All ages |

## What you can change when you extend it

Hivelines, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Hivelines sets:

| Rule | Type | What it does |
|---|---|---|
| `map.nodes` | Array | Each hive as `[x, y, owner, units, size]` on a 1280 by 720 board. Owner 0 is nobody, 1 is you, 2 is the rival. |
| `growth.rate` | float, 0 to 10 | How fast an owned hive grows, in units a second for each point of size. |
| `swarm.speed` | float, 20 to 1000 | How fast a swarm flies, in pixels a second. |
| `rival.pace` | float, 0.2 to 10 | Seconds between the rival's moves. Smaller is harder. |
| `colours` | Dictionary | Hex colours for `back`, `grid`, `nobody`, `you` and `rival`. |
| `campaign.enabled` | bool | Show the garden tour when the default map is used. A custom map stays playable in Classic. |

Events Hivelines sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The board is on screen. | `board` (Node2D) |
| `swarm.sent` | A swarm left a hive. | `from` (int), `to` (int), `count` (int) |
| `hive.taken` | A hive changed owner. | `hive` (int), `owner` (int) |
| `match.over` | The garden objective is completed or the match ends (win or loss). | `won` (bool) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`board.gd`](board.gd) | A lightweight strategy-puzzle game: the colonies/swarms are data, not hundreds of nodes. |
| [`layer.gd`](layer.gd) | Hivelines: a 2D strategy root drawn entirely with lines and circles. |
| [`missions.gd`](missions.gd) | A tour of twelve authored pollination puzzles, with progressively introduced map topology and different win conditions. |

## Making your own game from it

You don't change Hivelines. You build a new game on top of it, which is yours.

1. In the app, open Hivelines and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Hivelines and puts
   it in the catalogue.

To read Hivelines exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/hivelines.git
```

## Who can change what

- **Hivelines:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Hivelines can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
