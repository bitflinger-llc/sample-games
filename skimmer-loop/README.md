# Skimmer Loop

> **This is a sample game, kept here for reference.** Bitflinger made it to
> show one way of building a game on Bitflinger Games. Read it, copy ideas
> from it, and build on it in the app. This GitHub copy is read-only: it
> isn't where the game is changed, and pull requests here aren't merged.

Hover-craft races round a short glowing loop, for up to eight players online, or against bots.

| | |
|---|---|
| Play it | Open **Bitflinger Games** and search for *Skimmer Loop* |
| Built on | Nothing. It's a root: a game that starts from scratch |
| Version here | 1.0.0, the version in the catalogue |
| Rating | All ages |
| What it teaches | [Race other players online](https://docs.godot.bitflinger.net/guide/ways-to-extend/race-others-online.html) |

## What you can change when you extend it

Skimmer Loop, the root of this game, opens `rules.*`.
A game built on this one can change those, except what's sealed.

Rules Skimmer Loop sets:

| Rule | Type | What it does |
|---|---|---|
| `loop.laps` | int, 1 to 9 | Laps in a race. |
| `loop.speed` | float, 10 to 40 | Top speed on the track, in metres a second. Off the track is half that; a boost pad gives half as much again. |
| `loop.bots` | int, 0 to 7 | How many bots race you when nobody else is in the room. |
| `sky.hour` | float, 0 to 24 | The hour the shared jewel sky shows. 22 and later is night. |

Events Skimmer Loop sends:

| Event | When | What it carries |
|---|---|---|
| `world.ready` | The loop is built. The sky material and the two lights come with it. | `game` (Node), `world` (Node3D), `environment` (Environment), `sky` (ShaderMaterial), `sun` (DirectionalLight3D), `fill` (DirectionalLight3D) |
| `race.finished` | You crossed the line after the last lap. | `place` (int), `seconds` (float) |

## The files

| File | What |
|---|---|
| [`variation.json`](variation.json) | The game's name, details, and what it opens and seals |
| [`craft.gd`](craft.gd) | One skimmer: a low hover-craft in a jewel colour with a glow under it. |
| [`hud.gd`](hud.gd) | What's on the screen over the loop: the lap board, the countdown, notes, the two steering halves for thumbs, and the players menu with emotes and Report and Block. |
| [`layer.gd`](layer.gd) | Skimmer Loop: hover-craft races round a short glowing loop, for two to eight players online, or you against bots. |
| [`room.gd`](room.gd) | Everything Skimmer Loop says to other players, and hears back, goes through here and through Bitflinger.net. |
| [`track.gd`](track.gd) | The loop's shape: an oval with three gentle bulges, sampled into points. |

## Making your own game from it

You don't change Skimmer Loop. You build a new game on top of it, which is yours.

1. In the app, open Skimmer Loop and tap **Extend this**. That makes your own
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
3. **Publish** in the app builds your latest version over Skimmer Loop and puts
   it in the catalogue.

To read Skimmer Loop exactly as it's published, clone it:

```sh
git clone https://prod.godot.bitflinger.net/git/bitflinger-demos/skimmer-loop.git
```

## Who can change what

- **Skimmer Loop:** only Bitflinger, through Bitflinger Games. This GitHub copy
  follows the published game; changes made here go nowhere.
- **Your game:** only you, its owner, can push to it and publish it.
  Anyone can build their own game on it.
- **What a game built on Skimmer Loop can change** is what its root opens and
  nothing seals, above. Publishing refuses anything else.

## Learn more

- [Bitflinger Games docs](https://docs.godot.bitflinger.net/): lessons, the guide and the reference
- [Extending a game](https://docs.godot.bitflinger.net/guide/extending-a-game.html)
- [How a game is built](https://docs.godot.bitflinger.net/guide/how-a-game-is-built.html)
- [Checking and playing](https://docs.godot.bitflinger.net/guide/checking-and-playing.html)
- [The Variations API](https://docs.godot.bitflinger.net/reference/variations.html)
