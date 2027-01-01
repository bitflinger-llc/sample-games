# Glint Grid

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

A quick paint race for two to eight: glide over a grid of gems, turn tiles your colour, and grab the glint for a burst. Most tiles in 90 seconds wins.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Glint Grid* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [One player runs the room](https://docs.godot.bitflinger.net/guide/ways-to-extend/one-player-runs-the-room.html) |

## What you can change when you extend it

Glint Grid, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Sealed, so no game built on this one can change it: `rules.grid.size`.

Rules Glint Grid sets:

| Rule | Type | What it does |
|---|---|---|
| `grid.size` | int, 8 to 12 | Tiles across and down. Sealed: every player in a room must have the same grid. |
| `round.seconds` | float, 5 to 300 | How long a round lasts. |
| `step.seconds` | float, 0.08 to 0.5 | Seconds a player takes to glide one tile. Only the player who runs the room uses it. |
| `glint.radius` | int, 0 to 4 | How far a glint's burst of colour reaches, in tiles. |
| `bots` | int, 0 to 6 | Bots that join a game played offline or in practice, besides the practice partner. |

Events Glint Grid sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The grid is on screen. | `arena` (Control) |
| `round.began` | A round has started. | `players` (int) |
| `round.ended` | A round is over. `tiles` has each colour's count, by seat. | `tiles` (Dictionary), `winner` (int) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`arena.gd`](arena.gd) | The grid, drawn as cut gems, and the players gliding over it. |
| [`hud.gd`](hud.gd) | The words and buttons over the grid: the tiles each player holds, the clock, the emotes, and the players menu with Report and Block. |
| [`layer.gd`](layer.gd) | Glint Grid: everyone glides over one grid of gems at once, and every tile they cross turns their colour. |
| [`room.gd`](room.gd) | The room: everything Glint Grid says to Bitflinger.net, and hears from it. |

## Making your own game from it

You don't change Glint Grid. You build a new game on top of it, which is yours.

1. In the app, open Glint Grid and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Glint Grid and puts
   it in the catalogue.

To read Glint Grid exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/glint-grid.git
```

## Who can change what

- **Glint Grid:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Glint Grid can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
